import SwiftUI

struct SubscriptionSettingsView: View {
    @StateObject private var subscription = SubscriptionManager.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                tierSection
                Divider()
                managedKeySection
                Divider()
                proFeaturesSection
            }
            .padding(20)
        }
    }

    // MARK: - Tier Section

    private var tierSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Subscription Plan")
                .font(.headline)

            Picker("Plan", selection: $subscription.currentTier) {
                ForEach(SubscriptionTier.allCases) { tier in
                    HStack {
                        Text(tier.displayName)
                        Text(tier.price)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .tag(tier)
                }
            }
            .labelsHidden()
            .pickerStyle(.radioGroup)

            Text(subscription.currentTier.tierDescription)
                .font(.caption)
                .foregroundColor(.secondary)

            Text("Payment integration coming soon. This is a simulation toggle for testing.")
                .font(.caption2)
                .foregroundColor(.orange)
                .padding(.top, 2)
        }
    }

    // MARK: - Managed Key Section

    private var managedKeySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Managed API Key")
                    .font(.headline)
                Text("$2.99/month add-on")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Toggle(isOn: $subscription.isManagedKeyEnabled) {
                VStack(alignment: .leading) {
                    Text("Use our API key")
                    Text("No need to bring your own key. Limited to Haiku & Gemini Flash. 50 actions/day.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            if subscription.isManagedKeyEnabled {
                HStack(spacing: 8) {
                    Image(systemName: "gauge.with.dots.needle.50percent")
                        .foregroundColor(subscription.managedKeyDailyActionsRemaining > 10 ? .green : .orange)
                    Text("\(subscription.managedKeyDailyActionsRemaining)/\(SubscriptionManager.managedKeyDailyLimit) actions remaining today")
                        .font(.caption)
                        .foregroundColor(subscription.managedKeyDailyActionsRemaining > 10 ? .green : .orange)
                }
                .padding(8)
                .background(Color.blue.opacity(0.08))
                .cornerRadius(8)
            }
        }
    }

    // MARK: - Pro Features List

    private var proFeaturesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Pro Features")
                .font(.headline)

            ForEach(ProFeature.allCases) { feature in
                HStack(spacing: 8) {
                    Image(systemName: subscription.isFeatureUnlocked(feature) ? "checkmark.circle.fill" : "lock.fill")
                        .foregroundColor(subscription.isFeatureUnlocked(feature) ? .green : .secondary)
                        .frame(width: 20)
                    Image(systemName: feature.icon)
                        .foregroundColor(.accentColor)
                        .frame(width: 20)
                    Text(feature.displayName)
                        .font(.callout)
                    Spacer()
                    if !subscription.isFeatureUnlocked(feature) {
                        Text("Pro")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.15))
                            .foregroundColor(.orange)
                            .cornerRadius(4)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }
}
