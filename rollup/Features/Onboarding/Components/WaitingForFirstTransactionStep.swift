import SwiftUI
import SwiftData

struct WaitingForFirstTransactionStep: View {
    @EnvironmentObject var transactionsManager: TransactionsManager
    @EnvironmentObject var settingsManager: SettingsManager

    let onCompleted: () -> Void

    private var isReady: Bool { transactionsManager.totalCount > 0 }

    var body: some View {
        ScrollView {
            OnboardingAppearingContent {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Waiting for your first transaction")
                        .font(.system(size: 28, weight: .semibold))

                    Text("Make any MoMo, Telecel, or StanChart transaction. When the SMS arrives, Rollup updates automatically.")
                        .font(.system(size: 16, weight: .regular))
                        .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Last event")
                                .font(.system(size: 15, weight: .semibold))
                            Spacer()
                            Text(transactionsManager.lastEventAtText)
                                .font(.system(size: 15, weight: .regular))
                                .foregroundStyle(.secondary)
                        }

                        HStack {
                            Text("Detected transactions")
                                .font(.system(size: 15, weight: .semibold))
                            Spacer()
                            Text("\(transactionsManager.totalCount)")
                                .font(.system(size: 15, weight: .regular))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(16)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    Spacer(minLength: 0)
                }
                .padding(24)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onboardingGradient(OnboardingGradient.waiting)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomCTA(
                title: "Get Started",
                tint: .green,
                isEnabled: isReady,
                action: {
                    settingsManager.markOnboardingComplete()
                    onCompleted()
                }
            )
            .padding(.horizontal, 24)
            .padding(.bottom)
            .padding(.top, 10)
            .background(Color(.systemBackground))
        }
        .task {
            while transactionsManager.totalCount == 0 {
                await transactionsManager.importFromAppGroupInbox()
                try? await Task.sleep(for: .seconds(1.5))
            }
        }
    }
}

#Preview {
    do {
        let container = try ModelContainer(for: AppSettings.self, Transaction.self)
        let settings = SettingsManager(modelContext: container.mainContext)
        let tx = TransactionsManager(modelContext: container.mainContext, settingsManager: settings)

        return NavigationStack {
            WaitingForFirstTransactionStep(onCompleted: {})
                .environmentObject(tx)
                .modelContainer(container)
        }
    } catch {
        return Text("Preview error: \(error.localizedDescription)")
    }
}
