import SwiftUI

struct WelcomeView: View {
    let onSetup: () -> Void

    @State private var haptic = UIImpactFeedbackGenerator(style: .medium)

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Spacer()

            Text("Rollup")
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(.primary)

            Text("Track what you spent today, this week, this month.")
                .font(.system(size: 18, weight: .regular))
                .foregroundStyle(.secondary)

            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button {
                haptic.prepare()
                haptic.impactOccurred()
                onSetup()
            } label: {
                Text("Track My Spending")
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
            }
            .controlSize(.large)
            .buttonStyle(.glassProminent)
            .buttonSizing(.flexible)
            .tint(.green)
            .padding(.horizontal, 24)
            .padding(.bottom)
            .padding(.top, 10)
            .background(Color(.systemBackground))
        }
        .onAppear { haptic.prepare() }
    }
}

#Preview {
    NavigationStack {
        WelcomeView(onSetup: {})
    }
}
