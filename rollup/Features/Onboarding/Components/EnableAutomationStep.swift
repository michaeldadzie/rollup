import SwiftUI

struct EnableAutomationStep: View {
    let onContinue: () -> Void

    var body: some View {
        ScrollView {
            OnboardingAppearingContent {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Enable the Automation")
                        .font(.system(size: 28, weight: .semibold))

                    Text("In Shortcuts, create a Personal Automation so Rollup logs transactions automatically.")
                        .font(.system(size: 16, weight: .regular))
                        .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Create an automation")
                            .font(.system(size: 17, weight: .semibold))

                        VStack(alignment: .leading, spacing: 8) {
                            Text("When: When I Get a Message Containing ‘GHS’")
                            Text("Do: Run Shortcut “Log Transaction to Rollup”")
                            Text("Input: Shortcut Input (Message)")
                        }
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Allow it to run")
                            .font(.system(size: 17, weight: .semibold))

                        Text("If prompted, enable Run Immediately.")
                            .font(.system(size: 15, weight: .regular))
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    Button {
                        if let url = URL(string: "shortcuts://") {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Text("Open Shortcuts")
                            .foregroundColor(.green)
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.bordered)

                    Spacer(minLength: 0)
                }
                .padding(24)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onboardingGradient(OnboardingGradient.enable)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomCTA(
                title: "I’ve enabled the automation",
                tint: .green,
                isEnabled: true,
                action: onContinue
            )
            .padding(.horizontal, 24)
            .padding(.bottom)
            .padding(.top)
            .background(Color(.systemBackground))
        }
    }
}

#Preview {
    NavigationStack {
        EnableAutomationStep(onContinue: {})
    }
}
