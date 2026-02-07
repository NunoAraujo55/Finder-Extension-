import Cocoa
import FinderSync

final class MenuManager {

    // Action tags for menu items
    private enum ActionTag: Int {
        case summarize = 0
        case resume = 1
        case translate = 2
        case extract = 3
        case report = 4
        case settings = 100
    }

    func buildMenu(for menuKind: FIMenuKind) -> NSMenu {
        let menu = NSMenu(title: "Claude AI")

        // Only show for contextual menu on selected items
        guard menuKind == .contextualMenuForItems else {
            return menu
        }

        let actions: [(AIAction, ActionTag)] = [
            (.summarize, .summarize),
            (.resume, .resume),
            (.translate, .translate),
            (.extract, .extract),
            (.report, .report),
        ]

        for (action, tag) in actions {
            let item = NSMenuItem(
                title: "\(action.icon) \(action.title)",
                action: #selector(handleAction(_:)),
                keyEquivalent: ""
            )
            item.tag = tag.rawValue
            item.target = self
            menu.addItem(item)
        }

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(
            title: "\u{2699}\u{FE0F} Settings...",
            action: #selector(openSettings(_:)),
            keyEquivalent: ""
        )
        settingsItem.tag = ActionTag.settings.rawValue
        settingsItem.target = self
        menu.addItem(settingsItem)

        return menu
    }

    @objc func handleAction(_ sender: NSMenuItem) {
        guard let items = FIFinderSyncController.default().selectedItemURLs(),
              let fileURL = items.first else {
            showAlert(title: "No File Selected", message: "Please select a file to process.")
            return
        }

        let action: AIAction
        switch sender.tag {
        case ActionTag.summarize.rawValue: action = .summarize
        case ActionTag.resume.rawValue: action = .resume
        case ActionTag.translate.rawValue: action = .translate
        case ActionTag.extract.rawValue: action = .extract
        case ActionTag.report.rawValue: action = .report
        default: return
        }

        processFile(fileURL: fileURL, action: action)
    }

    @objc func openSettings(_ sender: NSMenuItem) {
        // Open the main app settings
        let bundleID = "com.aifinderhelper.app"
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            NSWorkspace.shared.openApplication(
                at: url,
                configuration: NSWorkspace.OpenConfiguration()
            )
        }
    }

    private func processFile(fileURL: URL, action: AIAction) {
        // Show progress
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
            alert.informativeText = "\(action.icon) \(action.title)\nFile: \(fileName)\n\nThe result will open automatically when ready."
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
}
