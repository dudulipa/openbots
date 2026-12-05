import SwiftUI
import UIKit

enum AppTheme {
    // Core Dark Surfaces
    static let background = Color(hex: 0x0D0D0D)
    static let drawerBackground = Color(hex: 0x0E0E10)
    static let surface = Color(hex: 0x161618)
    static let surfaceElevated = Color(hex: 0x1C1C1E)
    static let surfaceHighlight = Color(hex: 0x2A2A2E)
    static let glassFill = Color(hex: 0x18181A).opacity(0.86)

    // Borders & Dividers
    static let subtleBorder = Color.white.opacity(0.09)
    static let strongBorder = Color.white.opacity(0.16)
    static let divider = Color.white.opacity(0.07)

    // Typography Colors
    static let textPrimary = Color.white
    static let textSecondary = Color(hex: 0x8E8E93)
    static let textTertiary = Color(hex: 0x636366)

    // Semantic Accents
    static let accentBlue = Color(hex: 0x4A9EFF)
    static let statusGreen = Color(hex: 0x30D158)
    static let statusAmber = Color(hex: 0xFF9F0A)
    static let statusRed = Color(hex: 0xFF453A)
    static let openRouterMint = Color(hex: 0x32C49A)
    static let openRouterPurple = Color(hex: 0x8E6CFF)

    // Metrics
    static let cardRadius: CGFloat = 18
    static let controlRadius: CGFloat = 14
    static let pillRadius: CGFloat = 24
    static let bubbleRadius: CGFloat = 20
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }

    /// Returns a lighter or darker variant for plush shading.
    func adjustedBrightness(by amount: Double) -> Color {
        let uiColor = UIColor(self)
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0
        guard uiColor.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha) else {
            return self
        }
        let newBrightness = max(0.0, min(1.0, brightness + CGFloat(amount)))
        let newSaturation = amount > 0
            ? max(0.0, saturation - CGFloat(amount * 0.25))
            : min(1.0, saturation + CGFloat(abs(amount) * 0.15))
        return Color(
            hue: Double(hue),
            saturation: Double(newSaturation),
            brightness: Double(newBrightness),
            opacity: Double(alpha)
        )
    }
}
