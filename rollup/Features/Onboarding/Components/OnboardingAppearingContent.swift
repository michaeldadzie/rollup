import SwiftUI

struct OnboardingAppearingContent<Content: View>: View {
    @State private var isVisible = false
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .opacity(isVisible ? 1 : 0)
            .scaleEffect(isVisible ? 1 : 0.96)
            .onAppear {
                withAnimation(.easeOut(duration: 0.22)) {
                    isVisible = true
                }
            }
    }
}
