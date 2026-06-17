import SwiftUI

struct SubscriptionExpiringBanner: View {
    let daysRemaining: Int
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(NeonTheme.background)

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.subscriptionExpiringSoonBanner)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(NeonTheme.background)

                    Text(expiryText)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(NeonTheme.background.opacity(0.8))
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(NeonTheme.background.opacity(0.7))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(NeonTheme.primary)
            .clipShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var expiryText: String {
        switch daysRemaining {
        case 0:
            return L10n.subscriptionExpiringSoonSubtitle(daysRemaining: 0)
        case 1:
            return L10n.subscriptionExpiringSoonSubtitle(daysRemaining: 1)
        default:
            return L10n.subscriptionExpiringSoonSubtitle(daysRemaining: daysRemaining)
        }
    }
}
