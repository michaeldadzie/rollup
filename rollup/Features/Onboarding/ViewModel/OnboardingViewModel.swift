import Foundation
import SwiftUI
import Combine

@MainActor
final class OnboardingViewModel: ObservableObject {
    @Published var path: [OnboardingStep] = []

    private let settingsManager: SettingsManager
    private let transactionsManager: TransactionsManager

    init(settingsManager: SettingsManager, transactionsManager: TransactionsManager) {
        self.settingsManager = settingsManager
        self.transactionsManager = transactionsManager
    }

    func push(_ step: OnboardingStep) {
        withAnimation(.none) {
            path.append(step)
        }
    }

    func pop() {
        withAnimation(.none) {
            guard !path.isEmpty else { return }
            path.removeLast()
        }
    }

    func reset() {
        withAnimation(.none) {
            path = []
        }
    }

    var detectedTransactionsCount: Int {
        transactionsManager.totalCount
    }

    var lastEventAt: Date? {
        transactionsManager.lastEventAt
    }
}
