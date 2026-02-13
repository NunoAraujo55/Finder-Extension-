import SwiftUI

struct SettingsView: View {
    @StateObject private var config = ConfigManager.shared
    @State private var apiKeyInput: String = ""
    @State private var showingKey = false
    @State private var saveStatus: SaveStatus = .idle

    enum SaveStatus {
        case idle, saved, error(String)
    }

    /// The provider for the currently selected model
    private var currentProvider: AIProvider {
        config.selectedModel.provider
    }

    /// Access keychain through ConfigManager's dependency
    private var keychain: APIKeyManaging {
        config.keychain
    }

    var body: some View {
        TabView {
            generalTab
                .tabItem {
                    Label("General", systemImage: "gear")
                }

            SubscriptionSettingsView()
                .tabItem {
                    Label("Subscription", systemImage: "crown")
                }

            customPromptsTab
                .tabItem {
                    Label("Prompts", systemImage: "text.cursor")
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
        .frame(width: 500, height: 500)
        .onAppear {
            loadKeyForCurrentProvider()
        }
        .onChange(of: config.selectedModel) { _ in
            loadKeyForCurrentProvider()
        }
    }

    // MARK: - General Tab

    private var generalTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                // Model Selection
                VStack(alignment: .leading, spacing: 8) {
                    Text("Model")
                        .font(.headline)

                    Picker("Model", selection: $config.selectedModel) {
                        ForEach(SubscriptionManager.shared.availableModels(), id: \.self) { model in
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

                    if SubscriptionManager.shared.isManagedKeyEnabled {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.shield.fill")
                                .foregroundColor(.green)
                            Text("Using managed API key (\(SubscriptionManager.shared.managedKeyDailyActionsRemaining) actions remaining today)")
                                .font(.caption)
                        }
                        .padding(8)
                        .background(Color.green.opacity(0.08))
                        .cornerRadius(8)
                    }
                }

                Divider()

                // Dynamic API Key Section
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: currentProvider.icon)
                            .foregroundColor(currentProvider == .claude ? .purple : .blue)
                        Text("\(currentProvider.displayName) API Key")
                            .font(.headline)
                        Spacer()
                        if keychain.hasAPIKey(for: currentProvider) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .font(.caption)
                        }
                    }

                    HStack {
                        if showingKey {
                            TextField(currentProvider.keyPlaceholder, text: $apiKeyInput)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(.body, design: .monospaced))
                        } else {
                            SecureField(currentProvider.keyPlaceholder, text: $apiKeyInput)
                                .textFieldStyle(.roundedBorder)
                        }

                        Button(action: { showingKey.toggle() }) {
                            Image(systemName: showingKey ? "eye.slash" : "eye")
                        }
                        .help(showingKey ? "Hide key" : "Show key")
                    }

                    HStack {
                        Button("Save") { saveKey() }
                            .disabled(apiKeyInput.trimmingCharacters(in: .whitespaces).isEmpty)

                        if keychain.hasAPIKey(for: currentProvider) {
                            Button("Remove") {
                                keychain.deleteAPIKey(for: currentProvider)
                                apiKeyInput = ""
                                saveStatus = .idle
                                config.objectWillChange.send()
                            }
                            .foregroundColor(.red)
                        }

                        Spacer()
                        saveStatusView
                    }

                    Text("Get your API key from \(currentProvider.keyHelpURL)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(20)
        }
    }

    // MARK: - Custom Prompts Tab

    private var customPromptsTab: some View {
        if SubscriptionManager.shared.isFeatureUnlocked(.customPrompts) {
            AnyView(CustomPromptsView())
        } else {
            AnyView(
                VStack(spacing: 16) {
                    Spacer()
                    UpgradePromptView(feature: .customPrompts)
                    Text("Create your own prompts that appear in the Finder context menu.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    Spacer()
                }
                .padding(20)
            )
        }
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
                Text("Supported providers:")
                    .font(.headline)
                Text("Claude (Anthropic) and Gemini (Google)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text("Supported file types:")
                    .font(.headline)
                    .padding(.top, 4)
                Text("TXT, MD, CSV, JSON, XML, RTF, PDF, and code files")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text("v1.1.0")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(20)
    }

    // MARK: - Helpers

    @ViewBuilder
    private var saveStatusView: some View {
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

    private func loadKeyForCurrentProvider() {
        apiKeyInput = keychain.getAPIKey(for: currentProvider) ?? ""
        showingKey = false
        saveStatus = .idle
    }

    private func saveKey() {
        let key = apiKeyInput.trimmingCharacters(in: .whitespaces)
        guard !key.isEmpty else { return }

        if keychain.setAPIKey(key, for: currentProvider) {
            saveStatus = .saved
            config.objectWillChange.send()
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
