import SwiftUI

struct SettingsView: View {
    @StateObject private var config = ConfigManager.shared
    @State private var apiKeyInput: String = ""
    @State private var showingKey = false
    @State private var saveStatus: SaveStatus = .idle

    enum SaveStatus {
        case idle, saved, error(String)
    }

    var body: some View {
        TabView {
            generalTab
                .tabItem {
                    Label("General", systemImage: "gear")
                }

            usageTab
                .tabItem {
                    Label("Usage", systemImage: "chart.bar")
                }

            aboutTab
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
        }
        .frame(width: 480, height: 360)
        .onAppear {
            if let key = config.getAPIKey() {
                apiKeyInput = key
            }
        }
    }

    // MARK: - General Tab

    private var generalTab: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Claude API Key")
                        .font(.headline)

                    HStack {
                        if showingKey {
                            TextField("sk-ant-...", text: $apiKeyInput)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(.body, design: .monospaced))
                        } else {
                            SecureField("sk-ant-...", text: $apiKeyInput)
                                .textFieldStyle(.roundedBorder)
                        }

                        Button(action: { showingKey.toggle() }) {
                            Image(systemName: showingKey ? "eye.slash" : "eye")
                        }
                        .help(showingKey ? "Hide key" : "Show key")
                    }

                    HStack {
                        Button("Save Key") {
                            saveAPIKey()
                        }
                        .disabled(apiKeyInput.trimmingCharacters(in: .whitespaces).isEmpty)

                        if config.hasAPIKey {
                            Button("Remove Key") {
                                config.deleteAPIKey()
                                apiKeyInput = ""
                                saveStatus = .idle
                            }
                            .foregroundColor(.red)
                        }

                        Spacer()

                        switch saveStatus {
                        case .saved:
                            Label("Saved", systemImage: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .font(.caption)
                        case .error(let msg):
                            Label(msg, systemImage: "xmark.circle.fill")
                                .foregroundColor(.red)
                                .font(.caption)
                        case .idle:
                            EmptyView()
                        }
                    }

                    Text("Get your API key from console.anthropic.com")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Divider()

            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Model")
                        .font(.headline)

                    Picker("Model", selection: $config.selectedModel) {
                        ForEach(ClaudeModel.allCases) { model in
                            VStack(alignment: .leading) {
                                Text(model.displayName)
                                Text(model.description)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .tag(model)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.radioGroup)
                }
            }
        }
        .padding(20)
    }

    // MARK: - Usage Tab

    private var usageTab: some View {
        UsageView()
    }

    // MARK: - About Tab

    private var aboutTab: some View {
        VStack(spacing: 16) {
            Image(systemName: "brain")
                .font(.system(size: 48))
                .foregroundColor(.accentColor)

            Text("AI Finder Helper")
                .font(.title)
                .fontWeight(.bold)

            Text("AI-powered document processing\nright from your Finder context menu")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                Text("Supported file types:")
                    .font(.headline)
                Text("TXT, MD, CSV, JSON, XML, RTF, PDF, and code files")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text("v1.0.0")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(20)
    }

    // MARK: - Helpers

    private func saveAPIKey() {
        let key = apiKeyInput.trimmingCharacters(in: .whitespaces)
        guard !key.isEmpty else { return }

        if config.setAPIKey(key) {
            saveStatus = .saved
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                saveStatus = .idle
            }
        } else {
            saveStatus = .error("Failed to save key")
        }
    }
}

#if DEBUG
#Preview {
    SettingsView()
}
#endif
