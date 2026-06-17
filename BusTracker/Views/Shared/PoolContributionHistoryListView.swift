import SwiftUI

struct PoolContributionHistoryListView: View {
    let items: [PoolContributionHistoryItem]
    let onBack: () -> Void

    var body: some View {
        ZStack {
            NeonTheme.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                historyTopBar

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.poolContributionHistoryTitle)
                                .font(.system(size: 28, weight: .black, design: .rounded))
                                .foregroundStyle(NeonTheme.onSurface)
                                .tracking(1)

                            Rectangle()
                                .fill(NeonTheme.primary)
                                .frame(width: 48, height: 4)
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 8)

                        contributionList(items)
                    }
                    .padding(.bottom, 32)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var historyTopBar: some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(NeonTheme.secondary)
                    .padding(10)
                    .background(NeonTheme.surfaceContainer)
                    .clipShape(Rectangle())
                    .overlay(
                        Rectangle()
                            .stroke(NeonTheme.secondary.opacity(0.35), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
        .background(NeonTheme.surface.opacity(0.8))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(NeonTheme.primary.opacity(0.2))
                .frame(height: 1)
        }
    }

    private func contributionList(_ items: [PoolContributionHistoryItem]) -> some View {
        VStack(spacing: 0) {
            if items.isEmpty {
                Text(L10n.poolContributionHistoryEmpty)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(NeonTheme.onSurfaceVariant)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
            } else {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    contributionHistoryRow(item)
                    if index < items.count - 1 {
                        Rectangle()
                            .fill(NeonTheme.outline.opacity(0.2))
                            .frame(height: 1)
                            .padding(.horizontal, 16)
                    }
                }
            }
        }
        .background(NeonTheme.surfaceContainerHigh)
        .clipShape(Rectangle())
        .overlay(
            Rectangle()
                .stroke(NeonTheme.primary.opacity(0.35), lineWidth: 1)
        )
        .padding(.horizontal, 24)
    }

    private func contributionHistoryRow(_ item: PoolContributionHistoryItem) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Text(item.memberName)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(NeonTheme.onSurface)
            Spacer(minLength: 8)
            Text(item.amountText)
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundStyle(NeonTheme.primary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}
