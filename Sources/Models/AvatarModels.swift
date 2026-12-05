import SwiftUI

enum AvatarStyle: String, CaseIterable, Identifiable, Codable, Hashable {
    case plush
    case flat

    var id: String { rawValue }

    var title: String {
        switch self {
        case .plush: return "Pelúcia"
        case .flat: return "Plano"
        }
    }
}

enum AvatarShape: String, CaseIterable, Identifiable, Codable, Hashable {
    case circle
    case blob
    case squircle
    case capsule
    case triangle
    case hexagon
    case cloud
    case softSquare
    case diamond
    case pentagon
    case ghost
    case jellyfish
    case octopus

    var id: String { rawValue }

    var title: String {
        switch self {
        case .circle: return "Círculo"
        case .blob: return "Orgânico"
        case .squircle: return "Quadrado"
        case .capsule: return "Cápsula"
        case .triangle: return "Triângulo"
        case .hexagon: return "Hexágono"
        case .cloud: return "Nuvem"
        case .softSquare: return "Almofada"
        case .diamond: return "Losango"
        case .pentagon: return "Pentágono"
        case .ghost: return "Fantasma"
        case .jellyfish: return "Água-viva"
        case .octopus: return "Polvo"
        }
    }

    /// Slight vertical optical offset for placing eyes in the visual center of each shape.
    var eyeOffsetYRatio: CGFloat {
        switch self {
        case .triangle: return 0.10
        case .cloud: return 0.04
        case .pentagon: return 0.03
        case .octopus: return -0.08
        case .ghost: return -0.05
        case .jellyfish: return -0.04
        default: return 0.0
        }
    }

    /// Relative eye scale so eyes fit neatly even on narrow/tall shapes.
    var eyeScale: CGFloat {
        switch self {
        case .triangle: return 0.84
        case .capsule: return 0.88
        case .cloud: return 0.84
        case .octopus: return 0.82
        case .jellyfish: return 0.84
        default: return 1.0
        }
    }
}

enum AvatarEyeStyle: String, CaseIterable, Identifiable, Codable, Hashable {
    case classic
    case tilted
    case asymmetric
    case wide
    case happy
    case curious
    case focused
    case sleepy
    case wink
    case sparkle
    case chill
    case surprised

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: return "Clássico"
        case .tilted: return "Simpático"
        case .asymmetric: return "Divertido"
        case .wide: return "Curioso"
        case .happy: return "Feliz"
        case .curious: return "Atento"
        case .focused: return "Focado"
        case .sleepy: return "Calmo"
        case .wink: return "Piscada"
        case .sparkle: return "Brilho"
        case .chill: return "Zen"
        case .surprised: return "Surpreso"
        }
    }
}

enum AvatarColor: String, CaseIterable, Identifiable, Codable, Hashable {
    case coralRed
    case tangerine
    case amberGold
    case limeGreen
    case emerald
    case mintTeal
    case skyBlue
    case royalBlue
    case deepIndigo
    case periwinkle
    case electricViolet
    case hotMagenta
    case rosePink
    case berryCrimson
    case warmCocoa
    case sandBeige
    case coolSilver
    case obsidianSlate

    var id: String { rawValue }

    var hex: UInt {
        switch self {
        case .coralRed: return 0xE84435
        case .tangerine: return 0xEC8422
        case .amberGold: return 0xF0B829
        case .limeGreen: return 0x89C82B
        case .emerald: return 0x35C37E
        case .mintTeal: return 0x2DBB98
        case .skyBlue: return 0x33B0EB
        case .royalBlue: return 0x3B82F6
        case .deepIndigo: return 0x3B4CB8
        case .periwinkle: return 0x5B78F6
        case .electricViolet: return 0x8F62F7
        case .hotMagenta: return 0xDF4BB5
        case .rosePink: return 0xEE78A8
        case .berryCrimson: return 0x9E2B4B
        case .warmCocoa: return 0x855A3C
        case .sandBeige: return 0xD7BE94
        case .coolSilver: return 0xA8ADB5
        case .obsidianSlate: return 0x5E626B
        }
    }

    var color: Color {
        Color(hex: hex)
    }

    /// Optimal high-contrast foreground text color for user chat bubbles tinted with this agent color.
    var bubbleTextColor: Color {
        switch self {
        case .amberGold, .limeGreen, .emerald, .mintTeal, .skyBlue, .rosePink, .sandBeige, .coolSilver:
            return Color(hex: 0x091310)
        default:
            return .white
        }
    }

    var title: String {
        switch self {
        case .coralRed: return "Coral"
        case .tangerine: return "Laranja"
        case .amberGold: return "Âmbar"
        case .limeGreen: return "Lima"
        case .emerald: return "Esmeralda"
        case .mintTeal: return "Menta"
        case .skyBlue: return "Celeste"
        case .royalBlue: return "Azul"
        case .deepIndigo: return "Índigo"
        case .periwinkle: return "Safira"
        case .electricViolet: return "Violeta"
        case .hotMagenta: return "Magenta"
        case .rosePink: return "Rosa"
        case .berryCrimson: return "Vinho"
        case .warmCocoa: return "Cacau"
        case .sandBeige: return "Areia"
        case .coolSilver: return "Prata"
        case .obsidianSlate: return "Grafite"
        }
    }
}

struct AvatarSpec: Codable, Hashable {
    var style: AvatarStyle
    var shape: AvatarShape
    var eyes: AvatarEyeStyle
    var color: AvatarColor

    static var random: AvatarSpec {
        AvatarSpec(
            style: .plush,
            shape: AvatarShape.allCases.randomElement() ?? .triangle,
            eyes: AvatarEyeStyle.allCases.randomElement() ?? .asymmetric,
            color: AvatarColor.allCases.randomElement() ?? .hotMagenta
        )
    }
}
