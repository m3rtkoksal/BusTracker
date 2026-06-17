import Foundation

struct PoolModeHintParts: Equatable {
    let leading: String
    let highlighted: String
    let trailing: String
}

enum ShuttlePoolMode: String, Equatable, CaseIterable {
    case weekly
    case monthly
    case annual

    var targetAmount: Int {
        switch self {
        case .weekly: ShuttlePoolConfig.weeklyTarget
        case .monthly: ShuttlePoolConfig.monthlyTarget
        case .annual: ShuttlePoolConfig.annualTarget
        }
    }

    var extensionDays: Int {
        switch self {
        case .weekly: 7
        case .monthly: 30
        case .annual: 365
        }
    }

    @MainActor
    var displayTitle: String {
        switch self {
        case .weekly: L10n.poolModeWeekly
        case .monthly: L10n.poolModeMonthly
        case .annual: L10n.poolModeAnnual
        }
    }

    @MainActor
    func hintParts(memberCount: Int) -> PoolModeHintParts {
        switch self {
        case .weekly: L10n.poolWeeklyHintParts(memberCount: memberCount)
        case .monthly: L10n.poolMonthlyHintParts(memberCount: memberCount)
        case .annual: L10n.poolAnnualHintParts(memberCount: memberCount)
        }
    }
}

enum ShuttlePoolConfig {
    static let weeklyTarget = 50
    static let monthlyTarget = 99
    static let annualTarget = 999
    static let expiringSoonDays = 2
    static let contributionTiers = [50, 100, 250, 500, 1000]
}

enum ShuttlePoolProduct: Int, CaseIterable, Identifiable {
    case tier50 = 50
    case tier100 = 100
    case tier250 = 250
    case tier500 = 500
    case tier1000 = 1000

    var id: Int { rawValue }

    var amount: Int { rawValue }

    var productID: String {
        "com.mikatechnology.BusTracker.pool.\(rawValue)"
    }

    static var allProductIDs: [String] {
        allCases.map(\.productID)
    }

    static func matching(amount: Int) -> ShuttlePoolProduct? {
        allCases.first { $0.rawValue == amount }
    }
}

struct PoolContributionResult: Equatable {
    let poolCollected: Int
    let poolTarget: Int
    let activated: Bool
}

struct PoolContributionHistoryItem: Identifiable, Equatable {
    let id: String
    let memberName: String
    let amount: Int

    var amountText: String {
        ShuttlePoolDisplay.formatCurrency(amount)
    }
}

struct ShuttlePoolState: Equatable {
    var subscription: DriverSubscriptionInfo
    var poolMode: ShuttlePoolMode
    var poolTarget: Int
    var poolCollected: Int

    static let empty = ShuttlePoolState(
        subscription: .empty,
        poolMode: .monthly,
        poolTarget: ShuttlePoolConfig.monthlyTarget,
        poolCollected: 0
    )

    var remainingBalance: Int {
        max(0, poolTarget - poolCollected)
    }

    var isPoolComplete: Bool {
        poolCollected >= poolTarget
    }

    var isServiceOperational: Bool {
        subscription.isServiceOperational
    }

    var hasFullFeatures: Bool {
        subscription.hasFullFeatures
    }

    var capabilities: ShuttleCapabilities {
        ShuttleCapabilities.from(subscription: subscription)
    }
}

enum ShuttlePoolDisplay {
    @MainActor
    static func formatCurrency(_ amount: Int) -> String {
        L10n.poolCurrency(amount)
    }
}
