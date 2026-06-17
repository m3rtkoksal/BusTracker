import SwiftUI

struct PoolPaymentView: View {
    let groupID: String
    @Bindable var viewModel: DriverSubscriptionViewModel
    let onShowAllContributions: () -> Void
    @Environment(ShuttleStore.self) private var store
    @State private var contributionStore = PoolContributionStore()

    private var serviceMemberCount: Int {
        store.serviceMemberCount
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            poolModeSection
            contributionHistorySection
            tierSection
            payButton
                .padding(.horizontal, 24)
            if let error = contributionStore.lastError {
                Text(error)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.red.opacity(0.9))
                    .padding(.horizontal, 24)
            }
            Text(L10n.subscriptionPaymentHint)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(NeonTheme.outline)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
        }
        .task {
            await contributionStore.loadProducts()
        }
    }

    private var poolModeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(L10n.poolPaymentTitle)

            HStack(spacing: 8) {
                ForEach(ShuttlePoolMode.allCases, id: \.self) { mode in
                    modeButton(mode)
                }
            }
            .padding(.horizontal, 24)
        }
    }

    private var contributionHistorySection: some View {
        let previewItems = Array(viewModel.contributionHistory.prefix(3))
        let hasMore = viewModel.contributionHistory.count > 3

        return VStack(alignment: .leading, spacing: 12) {
            sectionHeader(L10n.poolContributionHistoryTitle)
            VStack(spacing: 0) {
                if previewItems.isEmpty {
                    Text(L10n.poolContributionHistoryEmpty)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(NeonTheme.onSurfaceVariant)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                } else {
                    ForEach(Array(previewItems.enumerated()), id: \.element.id) { index, item in
                        contributionHistoryRow(item)
                        if index < previewItems.count - 1 {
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

            if hasMore {
                Button(action: onShowAllContributions) {
                    Text(L10n.poolShowMoreContributions.uppercased())
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(NeonTheme.background)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(NeonTheme.secondary)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 24)
            }
        }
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

    private var tierSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(L10n.poolSelectAmount)
            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                spacing: 8
            ) {
                ForEach(ShuttlePoolProduct.allCases) { tier in
                    tierButton(tier)
                }
            }
            .padding(.horizontal, 24)
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(NeonTheme.primary)
                .frame(width: 3, height: 14)
            Text(title.uppercased())
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .tracking(1.5)
                .foregroundStyle(NeonTheme.onSurfaceVariant)
        }
        .padding(.horizontal, 24)
    }

    private func modeButton(_ mode: ShuttlePoolMode) -> some View {
        let isSelected = viewModel.selectedMembershipMode == mode
        return Button {
            viewModel.presentMembershipPurchase(mode)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(mode.displayTitle)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(isSelected ? NeonTheme.primary : NeonTheme.onSurfaceVariant)
                Text(ShuttlePoolDisplay.formatCurrency(mode.targetAmount))
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(isSelected ? NeonTheme.primary : NeonTheme.onSurface)
                modeHintLabel(mode: mode, memberCount: serviceMemberCount)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(isSelected ? NeonTheme.primary.opacity(0.12) : NeonTheme.surfaceContainer)
            .overlay {
                Rectangle()
                    .strokeBorder(
                        (isSelected ? NeonTheme.primary : NeonTheme.outline).opacity(isSelected ? 0.5 : 0.3),
                        lineWidth: isSelected ? 2 : 1
                    )
            }
        }
        .buttonStyle(.plain)
    }

    private func modeHintLabel(mode: ShuttlePoolMode, memberCount: Int) -> some View {
        let parts = mode.hintParts(memberCount: memberCount)
        return (Text(parts.leading) + Text(parts.highlighted).foregroundStyle(NeonTheme.secondary) + Text(parts.trailing))
            .font(.system(size: 10, weight: .medium, design: .rounded))
            .foregroundStyle(NeonTheme.onSurfaceVariant)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func tierButton(_ tier: ShuttlePoolProduct) -> some View {
        let isSelected = contributionStore.selectedTier == tier
        return Button {
            contributionStore.selectTier(tier)
        } label: {
            Text(contributionStore.displayPrice(for: tier))
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(isSelected ? NeonTheme.background : NeonTheme.onSurface)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(isSelected ? NeonTheme.primary : NeonTheme.surfaceContainer)
                .overlay {
                    Rectangle()
                        .strokeBorder(
                            isSelected ? NeonTheme.primary : NeonTheme.outline.opacity(0.35),
                            lineWidth: isSelected ? 2 : 1
                        )
                }
        }
        .buttonStyle(.plain)
    }

    private var payButton: some View {
        Button {
            Task { await purchase() }
        } label: {
            HStack(spacing: 8) {
                if contributionStore.isPurchasing {
                    ProgressView()
                        .tint(NeonTheme.background)
                }
                Text(L10n.poolPayButton.uppercased())
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .tracking(1.5)
            }
            .foregroundStyle(NeonTheme.background)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(contributionStore.selectedTier == nil ? NeonTheme.outline : NeonTheme.primary)
        }
        .buttonStyle(.plain)
        .disabled(contributionStore.selectedTier == nil || contributionStore.isPurchasing)
    }

    private func purchase() async {
        do {
            let result = try await contributionStore.purchaseSelectedTier(groupID: groupID)
            viewModel.applyContributionResult(result)
            viewModel.showSuccess(L10n.poolPurchaseSuccess)
            contributionStore.clearError()
            await viewModel.load(groupID: groupID, preferServer: true)
        } catch let error as PoolContributionError {
            if case .purchaseCancelled = error { return }
            contributionStore.reportError(error.localizedDescription ?? L10n.poolPurchaseBackendFailed)
        } catch {
            contributionStore.reportError(error.localizedDescription)
        }
    }
}

struct PoolBalanceSection: View {
    let poolCollected: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Rectangle()
                    .fill(NeonTheme.primary)
                    .frame(width: 3, height: 14)
                Text(L10n.poolBalanceSectionTitle.uppercased())
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(NeonTheme.onSurfaceVariant)
            }
            .padding(.horizontal, 24)

            Text(ShuttlePoolDisplay.formatCurrency(poolCollected))
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .foregroundStyle(NeonTheme.primary)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(16)
                .background(NeonTheme.surfaceContainerHigh)
                .clipShape(Rectangle())
                .overlay(
                    Rectangle()
                        .stroke(NeonTheme.primary.opacity(0.35), lineWidth: 1)
                )
                .padding(.horizontal, 24)
        }
    }
}
