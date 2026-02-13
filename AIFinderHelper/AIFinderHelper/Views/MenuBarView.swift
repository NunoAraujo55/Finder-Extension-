import SwiftUI

struct MenuBarView: View {
    @StateObject private var config = ConfigManager.shared
    @StateObject private var usage = UsageRepository.shared
    @StateObject private var subscription = SubscriptionManager.shared

    var onOpenSettings: (() -> Void)?
    var onOpenOutputFolder: (() -> Void)?
    var onOpenExtensionSettings: (() -> Void)?
    var onOpenChat: (() -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: config.selectedProvider.icon)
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
                    icon: "arrow.triangle.2.circlepath",
                    label: "Provider",
                    value: config.selectedProvider.displayName,
                    color: .accentColor
                )

                statusRow(
                    icon: "key",
                    label: "API Key",
                    value: config.hasAPIKey ? "Configured" : "Not Set",
                    color: config.hasAPIKey ? .green : .red
                )

                statusRow(
                    icon: "cpu",
                    label: "Model",
                    value: config.currentModelDisplayName,
                    color: .secondary
                )

                statusRow(
                    icon: "crown",
                    label: "Plan",
                    value: subscription.currentTier.displayName,
                    color: subscription.currentTier == .pro ? .orange : .secondary
                )

                statusRow(
                    icon: "chart.bar",
                    label: "Today",
                    value: "\(usage.usageStats.todayRequests) requests",
                    color: .secondary
                )

                if subscription.isManagedKeyEnabled {
                    statusRow(
                        icon: "gauge.with.dots.needle.50percent",
                        label: "Quota",
                        value: "\(subscription.managedKeyDailyActionsRemaining)/50",
                        color: subscription.managedKeyDailyActionsRemaining > 10 ? .green : .orange
                    )
                }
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
                    onOpenChat?()
                } label: {
                    Label("Open Chat", systemImage: "bubble.left.and.bubble.right")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)

                Button {
                    onOpenSettings?()
                } label: {
                    Label("Settings...", systemImage: "gear")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)

                Button {
                    onOpenOutputFolder?()
                } label: {
                    Label("Open Output Folder", systemImage: "folder")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)

                Divider()

                Button {
                    onOpenExtensionSettings?()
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
}

#if DEBUG
#Preview {
    MenuBarView()
}
#endif
