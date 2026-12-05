import SwiftUI

struct GlassCircleButton: View {
    let systemName: String
    var iconSize: CGFloat = 17
    var diameter: CGFloat = 42
    var tint: Color = .white
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: iconSize, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: diameter, height: diameter)
                .background(
                    ZStack {
                        Circle().fill(.ultraThinMaterial)
                        Circle().fill(AppTheme.surfaceElevated.opacity(0.55))
                    }
                )
                .overlay(
                    Circle()
                        .stroke(AppTheme.strongBorder, lineWidth: 0.8)
                )
        }
        .buttonStyle(.plain)
    }
}

/// Top-bar pill displaying active OpenRouter models with concentric luminous rings (matching reference aesthetic).
struct ActiveModelsPill: View {
    let activeCount: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                HStack(spacing: -8) {
                    ModelRingBadge(
                        symbol: "sparkles",
                        ringColor: Color(hex: 0x2DD4BF),
                        iconColor: Color(hex: 0xA78BFA)
                    )
                    ModelRingBadge(
                        symbol: "sun.max.fill",
                        ringColor: Color(hex: 0x34D399),
                        iconColor: Color(hex: 0xF97316)
                    )
                }

                if activeCount > 2 {
                    Text("+\(activeCount - 2)")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(AppTheme.textPrimary.opacity(0.92))
                }
            }
            .padding(.leading, 7)
            .padding(.trailing, 12)
            .frame(height: 42)
            .background(
                ZStack {
                    Capsule().fill(.ultraThinMaterial)
                    Capsule().fill(AppTheme.surfaceElevated.opacity(0.58))
                }
            )
            .overlay(
                Capsule()
                    .stroke(AppTheme.strongBorder, lineWidth: 0.8)
            )
        }
        .buttonStyle(.plain)
    }
}

private struct ModelRingBadge: View {
    let symbol: String
    let ringColor: Color
    let iconColor: Color

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(hex: 0x101214))
                .frame(width: 28, height: 28)

            Circle()
                .stroke(ringColor.opacity(0.35), lineWidth: 2.2)
                .frame(width: 27, height: 27)

            Circle()
                .trim(from: 0.08, to: 0.88)
                .stroke(ringColor, style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
                .frame(width: 23, height: 23)
                .rotationEffect(.degrees(-35))

            Image(systemName: symbol)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(iconColor)
        }
    }
}
