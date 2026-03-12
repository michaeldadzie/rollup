import SwiftUI

enum OnboardingGradient {
    static let install = Color(red: 0.35, green: 0.70, blue: 1.00)   // blue
    static let enable  = Color(red: 1.00, green: 0.72, blue: 0.35)   // orange
    static let waiting = Color(red: 0.60, green: 0.55, blue: 1.00)   // purple
}

private struct OnboardingGradientBackground: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let topColor: Color

    func body(content: Content) -> some View {
        content
            .background {
                GeometryReader { geo in
                    let height = geo.size.height
                    let top = colorScheme == .dark ? topColor.opacity(0.28) : topColor.opacity(0.85)
                    let mid = colorScheme == .dark ? topColor.opacity(0.12) : topColor.opacity(0.35)

                    ZStack(alignment: .top) {
                        Color(.systemBackground).ignoresSafeArea()

                        LinearGradient(
                            stops: [
                                .init(color: top, location: 0.0),
                                .init(color: mid, location: 0.30),
                                .init(color: Color(.systemBackground), location: 0.72),
                                .init(color: Color(.systemBackground), location: 1.0),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: height * 0.62)
                        .ignoresSafeArea()

                        if colorScheme == .dark {
                            Color.black.opacity(0.20)
                                .frame(height: height * 0.62)
                                .ignoresSafeArea()
                        }
                    }
                }
            }
    }
}

extension View {
    func onboardingGradient(_ topColor: Color) -> some View {
        modifier(OnboardingGradientBackground(topColor: topColor))
    }
}
