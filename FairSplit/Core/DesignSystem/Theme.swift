import SwiftUI
import UIKit

enum FSTheme {
    // Primary Brand Accent
    static let brandPrimary = Color(hex: "#14B892")
    static let brandPrimaryDark = Color(hex: "#0F9D7C")
    static let brandSoft = Color(light: "#E6F8F3", dark: "#10322B")

    // Surfaces
    static let background = Color(light: "#F6F8FA", dark: "#0B0F14")
    static let surfaceCard = Color(light: "#FFFFFF", dark: "#161C24")
    static let surfaceElevated = Color(light: "#F9FAFB", dark: "#1E2631")
    static let surfacePill = Color(light: "#F1F4F7", dark: "#222B38")
    static let borderSubtle = Color(light: "#E5E7EB", dark: "#26303D")

    // Text
    static let textPrimary = Color(light: "#111827", dark: "#F9FAFB")
    static let textMuted = Color(light: "#6B7280", dark: "#9CA3AF")

    // Semantic Money Colors
    static let moneyPositive = Color(light: "#10B981", dark: "#34D399")
    static let moneyPositiveBg = Color(light: "#E7F9F2", dark: "#123429")
    static let moneyNegative = Color(light: "#F97316", dark: "#FB923C")
    static let moneyNegativeBg = Color(light: "#FFF1E7", dark: "#382213")

    // Accent Chart Palette
    static let accentBlue = Color(hex: "#3B82F6")
    static let accentPurple = Color(hex: "#8B5CF6")
    static let accentAmber = Color(hex: "#F59E0B")
    static let accentPink = Color(hex: "#EC4899")
    static let accentSlate = Color(hex: "#64748B")

    // Corner Radii
    static let cardRadius: CGFloat = 18
    static let inputRadius: CGFloat = 14
    static let pillRadius: CGFloat = 999
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b, a: UInt64
        switch cleaned.count {
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 20, 184, 146)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }

    init(light: String, dark: String) {
        let lightColor = UIColor(Color(hex: light))
        let darkColor = UIColor(Color(hex: dark))
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? darkColor : lightColor
        })
    }
}

struct FSCardModifier: ViewModifier {
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = FSTheme.cardRadius
    var tintedBorder: Color? = nil

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(FSTheme.surfaceCard)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(tintedBorder ?? FSTheme.borderSubtle.opacity(0.65), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.035), radius: 10, x: 0, y: 4)
    }
}

extension View {
    func fsCard(padding: CGFloat = 16, cornerRadius: CGFloat = FSTheme.cardRadius, border: Color? = nil) -> some View {
        modifier(FSCardModifier(padding: padding, cornerRadius: cornerRadius, tintedBorder: border))
    }
}

struct FSPrimaryButtonStyle: ButtonStyle {
    var isEnabled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(isEnabled ? FSTheme.brandPrimary : FSTheme.brandPrimary.opacity(0.45))
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .animation(MotionTokens.snappy, value: configuration.isPressed)
    }
}

struct FSPressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(MotionTokens.snappy, value: configuration.isPressed)
    }
}
