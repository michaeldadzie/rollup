import SwiftUI

struct LockView: View {
    let onUnlock: () -> Void

    @State private var haptic = UIImpactFeedbackGenerator(style: .medium)

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Spacer()

            Image(systemName: "faceid")
                .font(.system(size: 64, weight: .semibold))
                .foregroundStyle(.primary)

            Text("UNLOCK THE APP TO\nCONTINUE")
                .font(.system(size: 34, weight: .black))
                .multilineTextAlignment(.leading)
                .foregroundStyle(.primary)

            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button {
                haptic.prepare()
                haptic.impactOccurred()
                onUnlock()
            } label: {
                Text("Unlock with Face ID")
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
    LockView(onUnlock: {})
}
