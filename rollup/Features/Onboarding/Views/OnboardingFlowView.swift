import SwiftUI
import SwiftData

struct OnboardingFlowView: View {
    @Environment(\.dismiss) private var dismiss

    @EnvironmentObject var settingsManager: SettingsManager
    @EnvironmentObject var transactionsManager: TransactionsManager
    @EnvironmentObject var onboardingViewModel: OnboardingViewModel

    private var currentStep: OnboardingStep {
        onboardingViewModel.path.last ?? .installShortcut
    }

    var body: some View {
        NavigationStack(path: $onboardingViewModel.path) {
            stepView(for: currentStep)
                .navigationDestination(for: OnboardingStep.self) { step in
                    stepView(for: step)
                }
        }
        .transaction { tx in
            tx.disablesAnimations = true
        }
    }

    @ViewBuilder
    private func stepView(for step: OnboardingStep) -> some View {
        switch step {
        case .installShortcut:
            InstallShortcutStep(
                onContinue: {
                    onboardingViewModel.push(.enableAutomation)
                }
            )
            .navigationBarBackButtonHidden(true)

        case .enableAutomation:
            EnableAutomationStep(
                onContinue: {
                    onboardingViewModel.push(.waitingForFirstTransaction)
                }
            )
            .navigationBarBackButtonHidden(false)

        case .waitingForFirstTransaction:
            WaitingForFirstTransactionStep(
                onCompleted: {
                    settingsManager.markOnboardingComplete()
                    dismiss()
                }
            )
            .navigationBarBackButtonHidden(false)
        }
    }
}
