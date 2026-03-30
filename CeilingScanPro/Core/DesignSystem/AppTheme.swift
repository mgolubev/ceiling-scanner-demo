import SwiftUI

enum AppTheme {
    static let accent = Color(red: 0.04, green: 0.56, blue: 0.57)
    static let accentStrong = Color(red: 0.02, green: 0.37, blue: 0.39)
    static let backgroundTop = Color(red: 0.96, green: 0.97, blue: 0.95)
    static let backgroundBottom = Color(red: 0.88, green: 0.92, blue: 0.90)
    static let cardBackground = Color.white.opacity(0.88)
    static let cardBackgroundHighlighted = Color.white.opacity(0.97)
    static let surfaceMuted = Color.white.opacity(0.62)
    static let textPrimary = Color(red: 0.11, green: 0.15, blue: 0.16)
    static let textSecondary = Color(red: 0.34, green: 0.39, blue: 0.40)
    static let outline = Color.black.opacity(0.08)
    static let success = Color(red: 0.18, green: 0.54, blue: 0.34)
    static let warning = Color(red: 0.77, green: 0.49, blue: 0.12)
    static let danger = Color(red: 0.73, green: 0.23, blue: 0.22)

    static let canvas = LinearGradient(
        colors: [backgroundTop, backgroundBottom],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

struct AppCardModifier: ViewModifier {
    let padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(AppTheme.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(AppTheme.outline, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.06), radius: 18, x: 0, y: 10)
    }
}

extension View {
    func appCard(padding: CGFloat = 18) -> some View {
        modifier(AppCardModifier(padding: padding))
    }
}
