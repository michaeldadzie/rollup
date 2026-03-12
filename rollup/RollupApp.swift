import SwiftUI
import SwiftData

@main
struct RollupApp: App {
    private let modelContainer: ModelContainer

    @StateObject private var settingsManager: SettingsManager
    @StateObject private var transactionsManager: TransactionsManager
    @StateObject private var onboardingViewModel: OnboardingViewModel

    init() {
        do {
            modelContainer = try RollupPersistence.makeModelContainer(enableCloudKit: RollupConfig.enableCloudKit)
        } catch {
            fatalError("failed to create model container \(error.localizedDescription)")
        }

        let settings = SettingsManager(modelContext: modelContainer.mainContext)
        _settingsManager = StateObject(wrappedValue: settings)

        let transactions = TransactionsManager(modelContext: modelContainer.mainContext, settingsManager: settings)
        _transactionsManager = StateObject(wrappedValue: transactions)

        let onboarding = OnboardingViewModel(settingsManager: settings, transactionsManager: transactions)
        _onboardingViewModel = StateObject(wrappedValue: onboarding)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settingsManager)
                .environmentObject(transactionsManager)
                .environmentObject(onboardingViewModel)
                .modelContainer(modelContainer)
        }
    }
}
