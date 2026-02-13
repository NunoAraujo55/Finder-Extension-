import SwiftUI

struct UpgradePromptView: View {
    let feature: ProFeature
    var onUpgrade: (() -> Void)?

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "lock.fill")
                .font(.title2)
                .foregroundColor(.orange)

            Text("\(feature.displayName)")
                .font(.caption)
                .fontWeight(.medium)

            Text("Pro feature")
                .font(.caption2)
                .foregroundColor(.secondary)

            Button("Upgrade") {
                if let onUpgrade = onUpgrade {
                    onUpgrade()
                } else {
                    // Testing: directly activate Pro
                    SubscriptionManager.shared.activatePro()
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Color.orange.opacity(0.05))
        .cornerRadius(10)
    }
}
