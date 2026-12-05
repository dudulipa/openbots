import SwiftUI

enum ModelTag: String, CaseIterable, Identifiable, Codable, Hashable {
    case reasoning = "Raciocínio"
    case fast = "Rápido"
    case code = "Código"
    case free = "Grátis"
    case vision = "Visão"

    var id: String { rawValue }

    var tintColor: Color {
        switch self {
        case .reasoning: return Color(hex: 0xA78BFA)
        case .fast: return Color(hex: 0x38BDF8)
        case .code: return Color(hex: 0x34D399)
        case .free: return Color(hex: 0x4ADE80)
        case .vision: return Color(hex: 0xF472B6)
        }
    }
}

struct OpenRouterModel: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let provider: String
    let contextWindow: String
    let pricePerMillion: String
    let isFree: Bool
    let tags: [ModelTag]
    let summary: String
    let badgeSymbol: String
    let accentHex: UInt
    var isFavorite: Bool

    var accentColor: Color {
        Color(hex: accentHex)
    }
}
