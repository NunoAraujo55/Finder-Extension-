import Cocoa
import FinderSync
import UserNotifications

class FinderSyncExtension: FIFinderSync {

    override init() {
        super.init()

        // Request notification permission
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }

        // Monitor all volumes so the menu appears everywhere
        let finderSync = FIFinderSyncController.default()
        if let mountedVolumes = FileManager.default.mountedVolumeURLs(
            includingResourceValuesForKeys: nil,
            options: [.skipHiddenVolumes]
        ) {
            finderSync.directoryURLs = Set(mountedVolumes)
        }

        // Also watch for volume mount/unmount
        let notificationCenter = NSWorkspace.shared.notificationCenter
        notificationCenter.addObserver(
            forName: NSWorkspace.didMountNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateWatchedDirectories()
        }
        notificationCenter.addObserver(
            forName: NSWorkspace.didUnmountNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateWatchedDirectories()
        }
    }

    private func updateWatchedDirectories() {
        if let mountedVolumes = FileManager.default.mountedVolumeURLs(
            includingResourceValuesForKeys: nil,
            options: [.skipHiddenVolumes]
        ) {
            FIFinderSyncController.default().directoryURLs = Set(mountedVolumes)
        }
    }

    // MARK: - Menu

    override func menu(for menuKind: FIMenuKind) -> NSMenu {
        let menu = NSMenu(title: "AI")

        guard menuKind == .contextualMenuForItems else {
            return menu
        }

        let actions: [(AIAction, Int)] = [
            (.summarize, 0),
            (.resume, 1),
            (.translate, 2),
            (.extract, 3),
            (.report, 4),
        ]

        for (action, tag) in actions {
            let item = NSMenuItem(
                title: action.title,
                action: #selector(handleAction(_:)),
                keyEquivalent: ""
            )
            item.tag = tag
            menu.addItem(item)
        }

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(
            title: "Settings...",
            action: #selector(openSettings(_:)),
            keyEquivalent: ""
        )
        settingsItem.tag = 100
        menu.addItem(settingsItem)

        return menu
    }

    // MARK: - Action Handling

    @objc func handleAction(_ sender: NSMenuItem) {
        guard let items = FIFinderSyncController.default().selectedItemURLs(),
              let fileURL = items.first else {
            sendNotification(title: "AI Finder Helper", body: "No file selected.")
            return
        }

        let action: AIAction
        switch sender.tag {
        case 0: action = .summarize
        case 1: action = .resume
        case 2: action = .translate
        case 3: action = .extract
        case 4: action = .report
        default: return
        }

        processFile(fileURL: fileURL, action: action)
    }

    @objc func openSettings(_ sender: NSMenuItem) {
        let bundleID = "com.aifinderhelper.app"
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            NSWorkspace.shared.openApplication(
                at: url,
                configuration: NSWorkspace.OpenConfiguration()
            )
        }
    }

    private func processFile(fileURL: URL, action: AIAction) {
        // Notify menu bar + show system notification
        notifyStarted(action: action, fileName: fileURL.lastPathComponent)
        sendNotification(
            title: "Processing Started",
            body: "\(action.title) — \(fileURL.lastPathComponent)"
        )

        Task {
            do {
                let processor = FileProcessor.shared
                let _ = try await processor.process(action: action, fileURL: fileURL)
                notifyFinished()
                sendNotification(
                    title: "Done!",
                    body: "\(action.title) finished for \(fileURL.lastPathComponent)"
                )
            } catch {
                notifyFailed(message: error.localizedDescription)
                sendNotification(
                    title: "Processing Failed",
                    body: error.localizedDescription
                )
            }
        }
    }

    // MARK: - System Notifications (banner popups)

    private func sendNotification(title: String, body: String) {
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

    // MARK: - Distributed Notifications (to main app menu bar)

    private func notifyStarted(action: AIAction, fileName: String) {
        DistributedNotificationCenter.default().postNotificationName(
            .init("com.aifinderhelper.processingStarted"),
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
    }

    private func notifyFinished() {
        DistributedNotificationCenter.default().postNotificationName(
            .init("com.aifinderhelper.processingFinished"),
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
    }

    private func notifyFailed(message: String) {
        DistributedNotificationCenter.default().postNotificationName(
            .init("com.aifinderhelper.processingFailed"),
            object: message,
            userInfo: nil,
            deliverImmediately: true
        )
    }

    override func beginObservingDirectory(at url: URL) {}
    override func endObservingDirectory(at url: URL) {}
}
