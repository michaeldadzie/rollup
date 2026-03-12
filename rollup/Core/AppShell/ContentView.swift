import SwiftUI

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase

    @EnvironmentObject var settingsManager: SettingsManager
    @EnvironmentObject var transactionsManager: TransactionsManager
    @EnvironmentObject var onboardingViewModel: OnboardingViewModel

    @State private var showOnboarding = false
    @State private var isUnlocked = false

    var body: some View {
        Group {
            if settingsManager.hasCompletedOnboarding {
                if settingsManager.faceIdEnabled && isUnlocked == false {
                    LockView {
                        Task {
                            let ok = await FaceIdAuth.authenticate()
                            if ok { isUnlocked = true }
                        }
                    }
                } else {
                    MainDashboardView()
                }
            } else {
                WelcomeView {
                    showOnboarding = true
                }
            }
        }
        .onAppear {
            if settingsManager.faceIdEnabled == false {
                isUnlocked = true
            }
        }
        .onChange(of: settingsManager.settingsVersion) { _, _ in
            if settingsManager.faceIdEnabled {
                isUnlocked = false
            } else {
                isUnlocked = true
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                DispatchQueue.main.async {
                    Haptics.prime()
                }

                Task {
                    await transactionsManager.importFromAppGroupInbox()
                }

                if settingsManager.hasCompletedOnboarding && settingsManager.faceIdEnabled && isUnlocked == false {
                    Task {
                        let ok = await FaceIdAuth.authenticate()
                        if ok { isUnlocked = true }
                    }
                }
            } else {
                if settingsManager.faceIdEnabled {
                    isUnlocked = false
                }
            }
        }
        .fullScreenCover(
            isPresented: Binding(
                get: { showOnboarding && !settingsManager.hasCompletedOnboarding },
                set: { showOnboarding = $0 }
            )
        ) {
            OnboardingFlowView()
                .environmentObject(settingsManager)
                .environmentObject(transactionsManager)
                .environmentObject(onboardingViewModel)
        }
    }
}
