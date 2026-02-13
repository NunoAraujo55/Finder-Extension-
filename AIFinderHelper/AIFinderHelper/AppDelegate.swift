import AppKit
import SwiftUI
import UserNotifications
import Combine

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var settingsWindow: NSWindow?
    private var chatWindow: NSWindow?
    private var chatViewModel: ChatViewModel?
    private var animationTimer: Timer?
    private var animationFrame: Int = 0
    private var cancellables = Set<AnyCancellable>()

    // SF Symbols used to animate a spinning progress in the menu bar
    private let progressFrames = [
        "circle.dotted",
        "circle.bottomhalf.filled",
        "circle.lefthalf.filled",
        "circle.tophalf.filled",
        "circle.righthalf.filled",
    ]

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBar()
        listenForNotifications()
        requestNotificationPermission()
        NSApp.setActivationPolicy(.accessory)
    }

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "brain", accessibilityDescription: "AI Finder Helper")
            button.action = #selector(togglePopover)
            button.target = self
        }

        let popover = NSPopover()
        popover.contentSize = NSSize(width: 280, height: 380)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: MenuBarView(
            onOpenSettings: { [weak self] in self?.openSettings() },
            onOpenOutputFolder: { [weak self] in self?.openOutputFolder() },
            onOpenExtensionSettings: { [weak self] in self?.openExtensionSettings() },
            onOpenChat: { [weak self] in self?.openChatWindow() }
        ))
        self.popover = popover
    }

    // MARK: - Notification Listeners

    private func listenForNotifications() {
        let center = DistributedNotificationCenter.default()

        // New: process request from Finder extension (opens chat window)
        center.addObserver(
            self,
            selector: #selector(handleProcessRequest(_:)),
            name: .init("com.aifinderhelper.processRequest"),
            object: nil
        )

        // Legacy: keep for backward compat (old extension versions)
        center.addObserver(
            self,
            selector: #selector(handleProcessingStarted(_:)),
            name: .init("com.aifinderhelper.processingStarted"),
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(handleProcessingFinished(_:)),
            name: .init("com.aifinderhelper.processingFinished"),
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(handleProcessingFailed(_:)),
            name: .init("com.aifinderhelper.processingFailed"),
            object: nil
        )
    }

    // MARK: - Process Request (from Finder extension → chat window)

    @objc private func handleProcessRequest(_ notification: Notification) {
        guard let payload = (notification as NSNotification).object as? String else {
            NSLog("[AIFinderHelper] handleProcessRequest: no payload")
            return
        }

        NSLog("[AIFinderHelper] handleProcessRequest payload: %@", payload)

        let components = payload.split(separator: "|", maxSplits: 1)
        guard components.count == 2 else {
            NSLog("[AIFinderHelper] handleProcessRequest: bad component count")
            return
        }

        let actionPart = String(components[0])
        guard let fileURL = URL(string: String(components[1])) else {
            NSLog("[AIFinderHelper] handleProcessRequest: bad file URL")
            return
        }

        // Check if this is a custom prompt (format: "custom_<uuid>")
        if actionPart.hasPrefix("custom_") {
            let uuidString = String(actionPart.dropFirst("custom_".count))
            NSLog("[AIFinderHelper] custom prompt UUID string: %@", uuidString)
            guard let promptID = UUID(uuidString: uuidString) else {
                NSLog("[AIFinderHelper] handleProcessRequest: bad UUID")
                return
            }
            DispatchQueue.main.async { [weak self] in
                NSLog("[AIFinderHelper] opening chat window for custom prompt")
                self?.openChatWindow(fileURL: fileURL, customPromptID: promptID)
            }
            return
        }

        // Standard built-in action
        guard let action = AIAction(rawValue: actionPart) else {
            NSLog("[AIFinderHelper] handleProcessRequest: unknown action %@", actionPart)
            return
        }
        DispatchQueue.main.async { [weak self] in
            self?.openChatWindow(fileURL: fileURL, action: action)
        }
    }

    // MARK: - Chat Window

    func openChatWindow(fileURL: URL? = nil, action: AIAction? = nil, customPromptID: UUID? = nil) {
        dismissPopover()

        let viewModel: ChatViewModel

        // If chat window already exists, reuse or replace
        if let existingWindow = chatWindow, existingWindow.isVisible,
           let existingVM = chatViewModel, fileURL == nil {
            // Just bring existing window to front (no new file)
            existingWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        // Create new view model (new conversation)
        viewModel = ChatViewModel()
        self.chatViewModel = viewModel

        let chatView = ChatWindowView(viewModel: viewModel)
        let hostingController = NSHostingController(rootView: chatView)

        if let existingWindow = chatWindow {
            // Reuse the window with new content
            existingWindow.contentViewController = hostingController
            existingWindow.makeKeyAndOrderFront(nil)
        } else {
            let window = NSWindow(contentViewController: hostingController)
            window.title = "AI Finder Helper"
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.setContentSize(NSSize(width: 780, height: 520))
            window.minSize = NSSize(width: 600, height: 400)
            // Position in top-right corner of the screen
            if let screen = NSScreen.main {
                let screenFrame = screen.visibleFrame
                let windowSize = window.frame.size
                let x = screenFrame.maxX - windowSize.width - 16
                let y = screenFrame.maxY - windowSize.height - 16
                window.setFrameOrigin(NSPoint(x: x, y: y))
            }
            self.chatWindow = window
            window.makeKeyAndOrderFront(nil)
        }

        NSApp.activate(ignoringOtherApps: true)

        // Wire menu bar animation to processing state
        wireProcessingAnimation(viewModel: viewModel)

        // Start processing if file was provided
        if let fileURL = fileURL, let customPromptID = customPromptID {
            viewModel.startFromFinderCustomPrompt(fileURL: fileURL, promptID: customPromptID)
        } else if let fileURL = fileURL, let action = action {
            viewModel.startFromFinder(fileURL: fileURL, action: action)
        }
    }

    private func wireProcessingAnimation(viewModel: ChatViewModel) {
        cancellables.removeAll()
        viewModel.$isProcessing
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isProcessing in
                if isProcessing {
                    self?.startProgressAnimation()
                } else {
                    self?.stopProgressAnimation(success: viewModel.errorMessage == nil)
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Legacy Progress Notifications (backward compat)

    @objc private func handleProcessingStarted(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            self?.startProgressAnimation()
        }
    }

    @objc private func handleProcessingFinished(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            self?.stopProgressAnimation(success: true)
        }
    }

    @objc private func handleProcessingFailed(_ notification: Notification) {
        let errorMessage = (notification as NSNotification).object as? String ?? "Unknown error"
        DispatchQueue.main.async { [weak self] in
            self?.stopProgressAnimation(success: false)
            let alert = NSAlert()
            alert.messageText = "Processing Failed"
            alert.informativeText = errorMessage
            alert.alertStyle = .warning
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
    }

    // MARK: - Menu Bar Animation

    private func startProgressAnimation() {
        animationFrame = 0
        statusItem?.button?.image = NSImage(systemSymbolName: progressFrames[0], accessibilityDescription: "Processing...")

        animationTimer?.invalidate()
        animationTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.animationFrame = (self.animationFrame + 1) % self.progressFrames.count
            self.statusItem?.button?.image = NSImage(
                systemSymbolName: self.progressFrames[self.animationFrame],
                accessibilityDescription: "Processing..."
            )
        }
    }

    private func stopProgressAnimation(success: Bool) {
        animationTimer?.invalidate()
        animationTimer = nil

        let resultIcon = success ? "checkmark.circle.fill" : "xmark.circle.fill"
        statusItem?.button?.image = NSImage(systemSymbolName: resultIcon, accessibilityDescription: success ? "Done" : "Failed")

        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            self?.statusItem?.button?.image = NSImage(systemSymbolName: "brain", accessibilityDescription: "AI Finder Helper")
        }
    }

    // MARK: - System Notification

    private func showSystemNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Popover

    @objc private func togglePopover() {
        guard let popover = popover, let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    func dismissPopover() {
        popover?.performClose(nil)
    }

    func openSettings() {
        dismissPopover()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            if self?.settingsWindow == nil {
                let settingsView = SettingsView()
                let hostingController = NSHostingController(rootView: settingsView)
                let window = NSWindow(contentViewController: hostingController)
                window.title = "AI Finder Helper Settings"
                window.styleMask = [.titled, .closable, .miniaturizable]
                window.setContentSize(NSSize(width: 480, height: 440))
                window.center()
                self?.settingsWindow = window
            }
            self?.settingsWindow?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func openOutputFolder() {
        dismissPopover()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            let url = AppConfig.outputURL
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: url.path)
        }
    }

    func openExtensionSettings() {
        dismissPopover()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.ExtensionsPreferences")!)
        }
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }
}
