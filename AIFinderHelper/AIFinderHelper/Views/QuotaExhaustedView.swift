import SwiftUI

struct QuotaExhaustedView: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "gauge.with.dots.needle.100percent")
                .font(.title2)
                .foregroundColor(.red)

            Text("Daily Limit Reached")
                .font(.callout)
                .fontWeight(.medium)

            Text("You have used all 50 managed key actions for today. Add your own API key in Settings to continue, or wait until tomorrow.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Color.red.opacity(0.05))
        .cornerRadius(10)
    }
}
