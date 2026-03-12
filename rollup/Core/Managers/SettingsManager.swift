import Combine
import Foundation
import SwiftData

@MainActor
final class SettingsManager: ObservableObject {
    @Published var appSettings: AppSettings?
    @Published private(set) var settingsVersion: Int = 0

    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadOrCreateSettings()
    }

    var hasCompletedOnboarding: Bool {
        appSettings?.hasCompletedOnboarding ?? false
    }

    var preferredCurrency: String {
        appSettings?.preferredCurrency ?? "GHS"
    }

    var weekMode: WeekMode {
        appSettings?.weekCalculationMode ?? .rolling7Days
    }

    var monthMode: MonthMode {
        appSettings?.monthCalculationMode ?? .calendarMonth
    }

    var includePending: Bool {
        appSettings?.includePending ?? true
    }

    var faceIdEnabled: Bool {
        appSettings?.faceIdEnabled ?? false
    }

    func markOnboardingComplete() {
        ensureSettings()
        appSettings?.hasCompletedOnboarding = true
        appSettings?.updatedAt = Date()
        appSettings?.lastOnboardingEventAt = Date()
        save()
        bump()
    }

    func resetOnboarding() {
        ensureSettings()
        appSettings?.hasCompletedOnboarding = false
        appSettings?.updatedAt = Date()
        save()
        bump()
    }

    func completeOnboardingIfNeeded(hasAnyTransactions: Bool) {
        guard hasAnyTransactions else { return }
        if hasCompletedOnboarding == false {
            markOnboardingComplete()
        }
    }

    func setFaceIdEnabled(_ enabled: Bool) {
        ensureSettings()
        appSettings?.faceIdEnabled = enabled
        appSettings?.updatedAt = Date()
        save()
        bump()
    }

    func setIncludePending(_ enabled: Bool) {
        ensureSettings()
        appSettings?.includePending = enabled
        appSettings?.updatedAt = Date()
        save()
        bump()
    }

    func setWeekMode(_ mode: WeekMode) {
        ensureSettings()
        appSettings?.weekCalculationMode = mode
        appSettings?.updatedAt = Date()
        save()
        bump()
    }

    func setMonthMode(_ mode: MonthMode) {
        ensureSettings()
        appSettings?.monthCalculationMode = mode
        appSettings?.updatedAt = Date()
        save()
        bump()
    }

    func setLastImportAt(_ date: Date) {
        ensureSettings()
        appSettings?.lastImportAt = date
        appSettings?.updatedAt = Date()
        save()
        bump()
    }

    private func loadOrCreateSettings() {
        let descriptor = FetchDescriptor<AppSettings>()
        if let result = try? modelContext.fetch(descriptor).first {
            appSettings = result
        } else {
            let settings = AppSettings()
            modelContext.insert(settings)
            appSettings = settings
            save()
        }
        bump()
    }

    private func ensureSettings() {
        if appSettings == nil {
            let settings = AppSettings()
            modelContext.insert(settings)
            appSettings = settings
            save()
        }
    }

    private func save() {
        do {
            try modelContext.save()
        } catch {
            print("SettingsManager save error:", error.localizedDescription)
        }
    }

    private func bump() {
        settingsVersion &+= 1
        objectWillChange.send()
    }
}
