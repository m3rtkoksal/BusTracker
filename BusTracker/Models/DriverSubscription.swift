import Foundation

struct DriverSubscriptionInfo: Equatable {
    static let expiringSoonDays = ShuttlePoolConfig.expiringSoonDays

    var startDate: Date?
    var endDate: Date?

    /// Subscription is active (endDate >= today).
    var hasFullFeatures: Bool {
        guard let endDate else { return false }
        let today = HolidayMode.calendar.startOfDay(for: Date())
        return HolidayMode.calendar.startOfDay(for: endDate) >= today
    }

    /// Alias for hasFullFeatures.
    var isServiceOperational: Bool { hasFullFeatures }
    var isActive: Bool { hasFullFeatures }

    var daysRemaining: Int? {
        guard let endDate else { return nil }
        let today = HolidayMode.calendar.startOfDay(for: Date())
        let end = HolidayMode.calendar.startOfDay(for: endDate)
        return HolidayMode.calendar.dateComponents([.day], from: today, to: end).day
    }

    /// Subscription expires within 2 days.
    var isExpiringSoon: Bool {
        guard let daysRemaining else { return false }
        return daysRemaining >= 0 && daysRemaining <= Self.expiringSoonDays
    }

    static let empty = DriverSubscriptionInfo(startDate: nil, endDate: nil)
}

enum DriverSubscriptionDisplay {
    @MainActor
    static func formatDate(_ date: Date?) -> String {
        guard let date else { return "—" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: LanguageManager.shared.language.rawValue)
        formatter.dateFormat = "d MMMM yyyy"
        return formatter.string(from: date)
    }
}
