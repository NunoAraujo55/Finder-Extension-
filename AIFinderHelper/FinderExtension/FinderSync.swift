import Cocoa
import FinderSync

class FinderSyncExtension: FIFinderSync {

    let menuManager = MenuManager()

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
        return menuManager.buildMenu(for: menuKind)
    }

    // MARK: - Action Handling

    override func beginObservingDirectory(at url: URL) {
        // No-op: we observe everything
    }

    override func endObservingDirectory(at url: URL) {
        // No-op
    }
}
