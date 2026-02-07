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
            showAlert(title: "No File Selected", message: "Please select a file to process.")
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
        showProgressAlert(action: action, fileName: fileURL.lastPathComponent)

        Task {
            do {
                let processor = FileProcessor.shared
                let _ = try await processor.process(action: action, fileURL: fileURL)
            } catch {
                await MainActor.run {
                    showAlert(
                        title: "Processing Failed",
                        message: error.localizedDescription
                    )
                }
            }
        }
    }

    private func showProgressAlert(action: AIAction, fileName: String) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "Processing..."
            alert.informativeText = "\(action.title)\nFile: \(fileName)\n\nThe result will open automatically when ready."
            alert.alertStyle = .informational
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
    }

    private func showAlert(title: String, message: String) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = title
            alert.informativeText = message
            alert.alertStyle = .warning
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
    }

    override func beginObservingDirectory(at url: URL) {}
    override func endObservingDirectory(at url: URL) {}
}
