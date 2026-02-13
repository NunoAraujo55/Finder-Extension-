import Cocoa
import FinderSync

class FinderSyncExtension: FIFinderSync {

    override init() {
        super.init()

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

        // Load custom prompts from shared UserDefaults
        let customPrompts = loadCustomPrompts()
        if !customPrompts.isEmpty {
            menu.addItem(.separator())
            for (index, prompt) in customPrompts.enumerated() {
                let item = NSMenuItem(
                    title: prompt.name,
                    action: #selector(handleAction(_:)),
                    keyEquivalent: ""
                )
                // Use tags starting at 1000 to avoid collision with built-in actions
                item.tag = 1000 + index
                menu.addItem(item)
            }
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

    // MARK: - Custom Prompts

    private func loadCustomPrompts() -> [CustomPrompt] {
        guard let data = UserDefaults.shared.data(forKey: "customPrompts"),
              let prompts = try? JSONDecoder().decode([CustomPrompt].self, from: data) else {
            return []
        }
        return prompts
    }

    // MARK: - Action Handling

    @objc func handleAction(_ sender: NSMenuItem) {
        guard let items = FIFinderSyncController.default().selectedItemURLs(),
              let fileURL = items.first else {
            return
        }

        // Custom prompt tags start at 1000
        if sender.tag >= 1000 {
            let customPrompts = loadCustomPrompts()
            let index = sender.tag - 1000
            guard index < customPrompts.count else { return }
            let prompt = customPrompts[index]

            let payload = "custom_\(prompt.id.uuidString)|\(fileURL.absoluteString)"
            DistributedNotificationCenter.default().postNotificationName(
                .init("com.aifinderhelper.processRequest"),
                object: payload,
                userInfo: nil,
                deliverImmediately: true
            )

            let bundleID = "com.aifinderhelper.app"
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
                NSWorkspace.shared.openApplication(
                    at: url,
                    configuration: NSWorkspace.OpenConfiguration()
                )
            }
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
        // Relay the request to the main app via DistributedNotification.
        // The main app will open a chat window and handle all AI processing.
        let payload = "\(action.rawValue)|\(fileURL.absoluteString)"
        DistributedNotificationCenter.default().postNotificationName(
            .init("com.aifinderhelper.processRequest"),
            object: payload,
            userInfo: nil,
            deliverImmediately: true
        )

        // Also launch the main app if it's not running
        let bundleID = "com.aifinderhelper.app"
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            NSWorkspace.shared.openApplication(
                at: url,
                configuration: NSWorkspace.OpenConfiguration()
            )
        }
    }

    override func beginObservingDirectory(at url: URL) {}
    override func endObservingDirectory(at url: URL) {}
}
