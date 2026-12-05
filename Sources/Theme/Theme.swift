import SwiftUI
import UIKit

enum AppTheme {
    // Core Dark Surfaces aligned with OpenBot tokens-native.css
    static let background = Color(hex: 0x141414)
    static let drawerBackground = Color(hex: 0x121213)
    static let surface = Color(hex: 0x1D1D1F)
    static let surfaceElevated = Color(hex: 0x242426)
    static let surfaceHighlight = Color(hex: 0x2E2E32)
    static let glassFill = Color(hex: 0x262628).opacity(0.92)

    // Borders & Dividers
    static let subtleBorder = Color.white.opacity(0.08)
    static let strongBorder = Color.white.opacity(0.14)
    static let divider = Color.white.opacity(0.07)

    // Typography Colors
    static let textPrimary = Color.white
    static let textSecondary = Color(hex: 0x97979B)
    static let textTertiary = Color(hex: 0x6A6A6E)

    // Semantic Accents (OpenBot Native Dark)
    static let accentBlue = Color(hex: 0x42A0FF)
    static let statusGreen = Color(hex: 0x31CF76)
    static let statusAmber = Color(hex: 0xFF9412)
    static let statusRed = Color(hex: 0xFD2F3B)
    static let openRouterMint = Color(hex: 0x32C49A)
    static let openRouterPurple = Color(hex: 0xA882FF)

    // Metrics
    static let cardRadius: CGFloat = 16
    static let controlRadius: CGFloat = 14
    static let pillRadius: CGFloat = 24
    static let bubbleRadius: CGFloat = 20
}

extension AvatarColor {
    /// Subtle dark tinted chat backdrop ported from OpenBot packages/brand/src/chat-colors.ts
    var darkChatBackdrop: Color {
        switch self {
        case .coralRed, .berryCrimson: return Color(hex: 0x241514)
        case .tangerine, .warmCocoa: return Color(hex: 0x221710)
        case .amberGold, .sandBeige: return Color(hex: 0x201A0D)
        case .limeGreen, .emerald: return Color(hex: 0x122016)
        case .mintTeal: return Color(hex: 0x0B1E1C)
        case .skyBlue: return Color(hex: 0x0C1C23)
        case .royalBlue, .deepIndigo: return Color(hex: 0x121A26)
        case .periwinkle: return Color(hex: 0x171928)
        case .electricViolet: return Color(hex: 0x1C1625)
        case .hotMagenta: return Color(hex: 0x221520)
        case .rosePink: return Color(hex: 0x24151B)
        case .coolSilver, .obsidianSlate: return AppTheme.background
        }
    }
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
