import SwiftUI

struct UsageView: View {
    @StateObject private var config = ConfigManager.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Summary Cards
            HStack(spacing: 16) {
                statCard(
                    title: "Today",
                    value: "\(config.usageStats.todayRequests)",
                    subtitle: "requests",
                    icon: "clock",
                    color: .blue
                )

                statCard(
                    title: "Today Tokens",
                    value: formatNumber(config.usageStats.todayTokens),
                    subtitle: "tokens",
                    icon: "number",
                    color: .orange
                )

                statCard(
                    title: "All Time",
                    value: "\(config.usageStats.totalRequests)",
                    subtitle: "requests",
                    icon: "chart.bar.fill",
                    color: .green
                )

                statCard(
                    title: "Total Tokens",
                    value: formatNumber(config.usageStats.totalTokens),
                    subtitle: "tokens",
                    icon: "sum",
                    color: .purple
                )
            }

            // Recent Activity
            Text("Recent Activity")
                .font(.headline)

            if config.usageStats.results.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    Text("No activity yet")
                        .foregroundColor(.secondary)
                    Text("Right-click a file in Finder and select a Claude AI action")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(config.usageStats.results.suffix(20).reversed()) { result in
                    HStack {
                        Text(result.action.icon)
                        VStack(alignment: .leading) {
                            Text(result.action.title)
                                .font(.callout)
                                .fontWeight(.medium)
                            Text(result.sourceFile)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(result.success ? "Success" : "Failed")
                                .font(.caption)
                                .foregroundColor(result.success ? .green : .red)
                            Text(DateFormatter.display.string(from: result.timestamp))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .padding(20)
    }

    private func statCard(title: String, value: String, subtitle: String, icon: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundColor(color)
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(8)
        .background(color.opacity(0.1))
        .cornerRadius(8)
    }

    private func formatNumber(_ number: Int) -> String {
        if number >= 1_000_000 {
            return String(format: "%.1fM", Double(number) / 1_000_000)
        } else if number >= 1_000 {
            return String(format: "%.1fK", Double(number) / 1_000)
        }
        return "\(number)"
    }
}

#if DEBUG
#Preview {
    UsageView()
}
#endif
