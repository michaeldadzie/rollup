import SwiftUI

struct BottomCTA: View {
    let title: String
    let tint: Color
    let isEnabled: Bool
    let action: () -> Void

    @State private var haptic = UIImpactFeedbackGenerator(style: .medium)

    var body: some View {
        Button {
            guard isEnabled else { return }
            haptic.prepare()
            haptic.impactOccurred()
            action()
        } label: {
            Text(title)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
        }
        .controlSize(.large)
        .buttonStyle(.glassProminent)
        .buttonSizing(.flexible)
        .tint(tint)
        .disabled(!isEnabled)
        .onAppear { haptic.prepare() }
    }
}
