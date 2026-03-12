import SwiftUI

struct InstallShortcutStep: View {
    let onContinue: () -> Void

    var body: some View {
        ScrollView {
            OnboardingAppearingContent {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Install the Shortcut")
                        .font(.system(size: 28, weight: .semibold))

                    Text("Rollup uses a Shortcut to turn your transaction SMS alerts into entries. This stays on your phone.")
                        .font(.system(size: 16, weight: .regular))
                        .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("What you’re installing")
                            .font(.system(size: 17, weight: .semibold))

                        Text("A Shortcut that receives message text and saves the transaction to Rollup.")
                            .font(.system(size: 15, weight: .regular))
                            .foregroundStyle(.secondary)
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
        .onboardingGradient(OnboardingGradient.install)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomCTA(
                title: "Install Shortcut",
                tint: .green,
                isEnabled: !RollupConfig.shortcutInstallURLString.contains("PLACEHOLDER"),
                action: {
                    if let url = URL(string: RollupConfig.shortcutInstallURLString) {
                        UIApplication.shared.open(url)
                    }
                    onContinue()
                }
            )
            .padding(.horizontal, 24)
            .padding(.bottom)
            .padding(.top, 10)
            .background(Color(.systemBackground))
        }
    }
}

#Preview {
    NavigationStack {
        InstallShortcutStep(onContinue: {})
    }
}
