import SwiftUI

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss

    @EnvironmentObject var settingsManager: SettingsManager
    @EnvironmentObject var transactionsManager: TransactionsManager

    var body: some View {
        NavigationStack {
            List {
                Section("Security") {
                    Toggle(isOn: Binding(
                        get: { settingsManager.faceIdEnabled },
                        set: { settingsManager.setFaceIdEnabled($0) }
                    )) {
                        Text("Face ID")
                    }
                }

                Section("Preferences") {
                    Toggle(isOn: Binding(
                        get: { settingsManager.includePending },
                        set: { settingsManager.setIncludePending($0) }
                    )) {
                        Text("Include pending")
                    }
                }

                Section("Time period calculation") {
                    Picker("Weekly", selection: Binding(
                        get: { settingsManager.weekMode },
                        set: { settingsManager.setWeekMode($0) }
                    )) {
                        Text("Rolling").tag(WeekMode.rolling7Days)
                        Text("Fixed").tag(WeekMode.fixedMonSun)
                    }

                    Picker("Monthly", selection: Binding(
                        get: { settingsManager.monthMode },
                        set: { settingsManager.setMonthMode($0) }
                    )) {
                        Text("Rolling").tag(MonthMode.rolling30Days)
                        Text("Fixed").tag(MonthMode.calendarMonth)
                    }
                }

                Section("Data") {
                    Button(role: .destructive) {
                        Task {
                            await transactionsManager.clearAllData()
                            settingsManager.resetOnboarding()
                        }
                    } label: {
                        Text("Clear local data")
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
