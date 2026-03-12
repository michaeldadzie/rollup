import Foundation

enum OnboardingStep: Hashable, CaseIterable {
    case installShortcut
    case enableAutomation
    case waitingForFirstTransaction
}
