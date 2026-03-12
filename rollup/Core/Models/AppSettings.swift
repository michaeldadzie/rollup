import Foundation
import SwiftData

enum WeekMode: String, Codable, CaseIterable {
    case rolling7Days
    case fixedMonSun
}

enum MonthMode: String, Codable, CaseIterable {
    case rolling30Days
    case calendarMonth
}

enum Direction: String, Codable, CaseIterable {
    case debit
    case credit
}

enum Provider: String, Codable, CaseIterable {
    case mtnMomo
    case telecelCash
    case stanchart
    case unknown
}

@Model
final class AppSettings {
    @Attribute(.unique) var id: UUID

    var hasCompletedOnboarding: Bool
    var preferredCurrency: String

    var weekCalculationMode: WeekMode
    var monthCalculationMode: MonthMode

    var includePending: Bool
    var faceIdEnabled: Bool

    var lastOnboardingEventAt: Date?
    var lastImportAt: Date?

    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        hasCompletedOnboarding: Bool = false,
        preferredCurrency: String = "GHS",
        weekCalculationMode: WeekMode = .rolling7Days,
        monthCalculationMode: MonthMode = .calendarMonth,
        includePending: Bool = true,
        faceIdEnabled: Bool = false,
        lastOnboardingEventAt: Date? = nil,
        lastImportAt: Date? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.preferredCurrency = preferredCurrency
        self.weekCalculationMode = weekCalculationMode
        self.monthCalculationMode = monthCalculationMode
        self.includePending = includePending
        self.faceIdEnabled = faceIdEnabled
        self.lastOnboardingEventAt = lastOnboardingEventAt
        self.lastImportAt = lastImportAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
