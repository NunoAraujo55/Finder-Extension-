import AppKit
import SwiftUI
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var settingsWindow: NSWindow?
    private var animationTimer: Timer?
    private var animationFrame: Int = 0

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
        listenForProgressNotifications()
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
            onOpenExtensionSettings: { [weak self] in self?.openExtensionSettings() }
        ))
        self.popover = popover
    }

    // MARK: - Progress Notifications

    private func listenForProgressNotifications() {
        let center = DistributedNotificationCenter.default()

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

    @objc private func handleProcessingStarted(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            self?.startProgressAnimation()
            self?.showSystemNotification(title: "Processing Started", body: "Working on your file...")
        }
    }

    @objc private func handleProcessingFinished(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            self?.stopProgressAnimation(success: true)
            self?.showSystemNotification(title: "Done!", body: "Result has been saved and opened.")
        }
    }

    @objc private func handleProcessingFailed(_ notification: Notification) {
        let errorMessage = (notification as NSNotification).object as? String ?? "Unknown error"
        DispatchQueue.main.async { [weak self] in
            self?.stopProgressAnimation(success: false)
            // Show error in an alert so user can read it
            let alert = NSAlert()
            alert.messageText = "Processing Failed"
            alert.informativeText = errorMessage
            alert.alertStyle = .warning
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
    }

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

        // Show result icon briefly
        let resultIcon = success ? "checkmark.circle.fill" : "xmark.circle.fill"
        statusItem?.button?.image = NSImage(systemSymbolName: resultIcon, accessibilityDescription: success ? "Done" : "Failed")

        // Return to normal icon after 3 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            self?.statusItem?.button?.image = NSImage(systemSymbolName: "brain", accessibilityDescription: "AI Finder Helper")
        }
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
