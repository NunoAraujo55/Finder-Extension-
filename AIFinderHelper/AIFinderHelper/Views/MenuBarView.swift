import SwiftUI

struct MenuBarView: View {
    @StateObject private var config = ConfigManager.shared
    @State private var showingSettings = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "brain")
                    .font(.title2)
                    .foregroundColor(.accentColor)
                Text("AI Finder Helper")
                    .font(.headline)
                Spacer()
            }
            .padding()

            Divider()

            // Status
            VStack(alignment: .leading, spacing: 8) {
                statusRow(
                    icon: "key",
                    label: "API Key",
                    value: config.hasAPIKey ? "Configured" : "Not Set",
                    color: config.hasAPIKey ? .green : .red
                )
                
                statusRow(
                    icon: "cpu",
                    label: "Model",
                    value: config.selectedModel.displayName,
                    color: .secondary
                )

                statusRow(
                    icon: "chart.bar",
                    label: "Today",
                    value: "\(config.usageStats.todayRequests) requests",
                    color: .secondary
                )
            }
            .padding()

            Divider()

            // Quick Actions
            VStack(spacing: 4) {
                if !config.hasAPIKey {
                    Label("Set up your API key to get started", systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .padding(.vertical, 4)
                }

                Button {
                    showingSettings = true
                    NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
                } label: {
                    Label("Settings...", systemImage: "gear")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)

                Button {
                    NSWorkspace.shared.open(AppConfig.outputURL)
                } label: {
                    Label("Open Output Folder", systemImage: "folder")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)

                Divider()

                Button {
                    showExtensionInstructions()
                } label: {
                    Label("Enable Finder Extension", systemImage: "puzzlepiece.extension")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)

                Divider()

                Button {
                    NSApp.terminate(nil)
                } label: {
                    Label("Quit", systemImage: "power")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            }
            .padding(.vertical, 8)
        }
        .frame(width: 280)
    }

    private func statusRow(icon: String, label: String, value: String, color: Color) -> some View {
        HStack {
            Image(systemName: icon)
                .frame(width: 20)
                .foregroundColor(color)
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
        .font(.callout)
    }

    private func showExtensionInstructions() {
        let alert = NSAlert()
        alert.messageText = "Enable Finder Extension"
        alert.informativeText = """
        To enable the AI Finder extension:

        1. Open System Settings
        2. Go to Privacy & Security → Extensions
        3. Click Finder Extensions (or Added Extensions)
        4. Enable "AI Finder Helper"

        The extension will add a "Claude AI" menu to Finder's right-click context menu.
        """
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "OK")

        if alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.ExtensionsPreferences")!)
        }
    }
}

#if DEBUG
#Preview {
    MenuBarView()
}
#endif
