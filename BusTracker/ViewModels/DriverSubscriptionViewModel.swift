import Foundation
import FirebaseFirestore
import SwiftUI

@MainActor
@Observable
final class DriverSubscriptionViewModel {
    private(set) var poolState = ShuttlePoolState.empty
    private(set) var contributionHistory: [PoolContributionHistoryItem] = []
    private(set) var isLoading = false
    private(set) var toast: PopupPresentation?
    var selectedMembershipMode: ShuttlePoolMode = .monthly
    var pendingMembershipMode: ShuttlePoolMode?
    var isPurchasingMembership = false
    var membershipPurchaseError: String?

    var subscription: DriverSubscriptionInfo { poolState.subscription }

    var startDateText: String {
        DriverSubscriptionDisplay.formatDate(poolState.subscription.startDate)
    }

    var endDateText: String {
        DriverSubscriptionDisplay.formatDate(poolState.subscription.endDate)
    }

    var statusSubtitle: String {
        if poolState.subscription.isExpiringSoon, let days = poolState.subscription.daysRemaining {
            return L10n.subscriptionExpiringSoonSubtitle(daysRemaining: days)
        }
        if poolState.isServiceOperational {
            return endDateText
        }
        if poolState.poolCollected > 0 {
            return ShuttlePoolDisplay.formatCurrency(poolState.poolCollected)
        }
        return L10n.subscriptionInactive
    }

    var expiringSoonMessage: String? {
        guard poolState.subscription.isExpiringSoon,
              let days = poolState.subscription.daysRemaining else { return nil }
        return L10n.subscriptionExpiringSoonMessage(endDate: endDateText, daysRemaining: days)
    }

    var isExpiringSoon: Bool {
        poolState.subscription.isExpiringSoon
    }

    func load(groupID: String, preferServer: Bool = false) async {
        guard !groupID.isEmpty else {
            poolState = .empty
            return
        }
        isLoading = true
        defer { isLoading = false }
        let source: FirestoreSource = preferServer ? .server : .default
        poolState = await DriverSubscriptionService.fetchPoolState(groupID: groupID, source: source)
        contributionHistory = await ShuttlePoolService.fetchContributionHistory(groupID: groupID)
        if pendingMembershipMode == nil {
            selectedMembershipMode = poolState.poolMode
        }
    }

    func applyContributionResult(_ result: PoolContributionResult) {
        poolState.poolCollected = result.poolCollected
        poolState.poolTarget = result.poolTarget
    }

    func showSuccess(_ message: String) {
        toast = PopupPresentation(style: .success, title: L10n.success, message: message)
    }

    func clearToast() {
        toast = nil
    }

    func purchaseMembership(_ mode: ShuttlePoolMode, groupID: String) async throws -> PoolContributionResult {
        try await ShuttlePoolService.purchaseMembership(groupID: groupID, mode: mode)
    }

    func presentMembershipPurchase(_ mode: ShuttlePoolMode) {
        selectedMembershipMode = mode
        pendingMembershipMode = mode
        membershipPurchaseError = nil
    }

    func dismissMembershipPurchase() {
        pendingMembershipMode = nil
        membershipPurchaseError = nil
        isPurchasingMembership = false
    }

    func confirmMembershipPurchase(mode: ShuttlePoolMode, groupID: String) async {
        isPurchasingMembership = true
        membershipPurchaseError = nil
        defer { isPurchasingMembership = false }

        do {
            let result = try await purchaseMembership(mode, groupID: groupID)
            applyContributionResult(result)
            poolState.poolMode = mode
            selectedMembershipMode = mode
            showSuccess(L10n.poolMembershipPurchaseSuccess)
            dismissMembershipPurchase()
            await load(groupID: groupID, preferServer: true)
        } catch let error as PoolContributionError {
            membershipPurchaseError = error.localizedDescription ?? L10n.poolPurchaseBackendFailed
        } catch {
            membershipPurchaseError = error.localizedDescription
        }
    }
}
