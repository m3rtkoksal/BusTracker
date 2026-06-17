import Foundation

/// Feature access level based on subscription status.
enum ShuttleFeatureLevel: String, Equatable {
    case full
    case minimal
}

/// Tracks which features are available based on subscription.
struct ShuttleCapabilities: Equatable {
    let featureLevel: ShuttleFeatureLevel
    let daysRemaining: Int?
    let isExpiringSoon: Bool

    var hasFullFeatures: Bool { featureLevel == .full }

    /// Features that work in minimal mode.
    var canStartTrip: Bool { true }
    var canStopTrip: Bool { true }
    var canViewMap: Bool { true }

    /// Features that require full subscription.
    var canSetAttendance: Bool { hasFullFeatures }
    var canSetHolidayMode: Bool { hasFullFeatures }
    var canSavePickupLocation: Bool { hasFullFeatures }
    var canReceiveBoardingNotifications: Bool { hasFullFeatures }
    var canReceiveApproachNotifications: Bool { hasFullFeatures }
    var canSendDelayNotice: Bool { hasFullFeatures }

    static let full = ShuttleCapabilities(
        featureLevel: .full,
        daysRemaining: nil,
        isExpiringSoon: false
    )

    static let minimal = ShuttleCapabilities(
        featureLevel: .minimal,
        daysRemaining: nil,
        isExpiringSoon: false
    )

    static func from(subscription: DriverSubscriptionInfo) -> ShuttleCapabilities {
        ShuttleCapabilities(
            featureLevel: subscription.hasFullFeatures ? .full : .minimal,
            daysRemaining: subscription.daysRemaining,
            isExpiringSoon: subscription.isExpiringSoon
        )
    }
}

/// Localized messages for subscription-gated features.
enum SubscriptionGateMessage {
    @MainActor
    static var featureRequiresSubscription: String {
        L10n.featureRequiresSubscription
    }

    @MainActor
    static var subscriptionExpiringSoonBanner: String {
        L10n.subscriptionExpiringSoonBanner
    }
}
