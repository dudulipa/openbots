import SwiftUI

// MARK: - Deterministic Fast RNG for Plush Fur Texture

private struct SeededRNG {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func nextUInt64() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func nextDouble() -> Double {
        Double(nextUInt64() >> 11) / Double(1 << 53)
    }

    mutating func nextRange(_ minVal: Double, _ maxVal: Double) -> Double {
        minVal + (maxVal - minVal) * nextDouble()
    }
}

// MARK: - Analytic Shape Contours

enum AvatarContourBuilder {
    /// Returns a smooth, closed clockwise array of points inside `rect` (padded to leave room for plush fuzz).
    static func points(for shape: AvatarShape, in rect: CGRect, count: Int = 96) -> [CGPoint] {
        let insetRatio: CGFloat = 0.085
        let safeRect = rect.insetBy(dx: rect.width * insetRatio, dy: rect.height * insetRatio)
        let cx = safeRect.midX
        let cy = safeRect.midY
        let rx = safeRect.width * 0.5
        let ry = safeRect.height * 0.5

        let normalized: [CGPoint]
        switch shape {
        case .circle:
            normalized = samplePolar(count: count) { _ in (0.94, 0.94) }

        case .blob:
            normalized = samplePolar(count: count) { theta in
                let wobble = 1.0 + 0.055 * cos(theta - 0.6) + 0.035 * sin(2 * theta + 0.4)
                return (0.98 * wobble, 0.78 * wobble)
            }

        case .squircle:
            let n = 4.2
            normalized = (0..<count).map { idx in
                let t = (Double(idx) / Double(count)) * 2.0 * .pi - .pi / 2.0
                let ct = cos(t)
                let st = sin(t)
                let x = (ct >= 0 ? 1.0 : -1.0) * pow(abs(ct), 2.0 / n) * 0.92
                let y = (st >= 0 ? 1.0 : -1.0) * pow(abs(st), 2.0 / n) * 0.92
                return CGPoint(x: x, y: y)
            }

        case .capsule:
            normalized = sampleCapsule(halfWidth: 0.98, halfHeight: 0.58, count: count)

        case .triangle:
            let verts = [
                CGPoint(x: 0.0, y: -0.94),
                CGPoint(x: 0.94, y: 0.80),
                CGPoint(x: -0.94, y: 0.80)
            ]
            normalized = roundedPolygon(vertices: verts, cornerRadius: 0.44, samplesPerEdge: 12, samplesPerCorner: 14)

        case .hexagon:
            let r: Double = 0.95
            let verts = (0..<6).map { i -> CGPoint in
                let angle = Double(i) * (.pi / 3.0) // flat top & bottom, pointy sides
                return CGPoint(x: cos(angle) * r, y: sin(angle) * r * 0.92)
            }
            normalized = roundedPolygon(vertices: verts, cornerRadius: 0.30, samplesPerEdge: 6, samplesPerCorner: 10)

        case .cloud:
            normalized = (0..<count).map { idx in
                let t = (Double(idx) / Double(count)) * 2.0 * .pi - .pi / 2.0
                let lobe = 0.76 + 0.16 * cos(5.0 * (t + .pi / 2.0)) + 0.035 * cos(10.0 * (t + .pi / 2.0))
                return CGPoint(x: cos(t) * lobe * 1.05, y: sin(t) * lobe * 0.94)
            }

        case .softSquare:
            let verts = [
                CGPoint(x: -0.84, y: -0.88),
                CGPoint(x: 0.84, y: -0.88),
                CGPoint(x: 0.84, y: 0.88),
                CGPoint(x: -0.84, y: 0.88)
            ]
            normalized = roundedPolygon(vertices: verts, cornerRadius: 0.36, samplesPerEdge: 8, samplesPerCorner: 12)

        case .diamond:
            let verts = [
                CGPoint(x: 0.0, y: -0.96),
                CGPoint(x: 0.96, y: 0.0),
                CGPoint(x: 0.0, y: 0.96),
                CGPoint(x: -0.96, y: 0.0)
            ]
            normalized = roundedPolygon(vertices: verts, cornerRadius: 0.36, samplesPerEdge: 8, samplesPerCorner: 12)

        case .pentagon:
            let r: Double = 0.96
            let verts = (0..<5).map { i -> CGPoint in
                let angle = -Double.pi / 2.0 + Double(i) * (2.0 * .pi / 5.0)
                return CGPoint(x: cos(angle) * r, y: sin(angle) * r + 0.06)
            }
            normalized = roundedPolygon(vertices: verts, cornerRadius: 0.32, samplesPerEdge: 7, samplesPerCorner: 10)

        case .ghost:
            normalized = sampleGhost()

        case .jellyfish:
            normalized = sampleJellyfish()

        case .octopus:
            normalized = sampleOctopus()
        }

        let mapped = normalized.map { pt in
            CGPoint(x: cx + pt.x * rx, y: cy + pt.y * ry)
        }
        return ensureClockwise(mapped)
    }

    static func path(for shape: AvatarShape, in rect: CGRect) -> Path {
        let pts = points(for: shape, in: rect, count: 96)
        guard pts.count >= 3 else { return Path() }

        var path = Path()
        let firstMid = midpoint(pts[pts.count - 1], pts[0])
        path.move(to: firstMid)

        for i in 0..<pts.count {
            let current = pts[i]
            let next = pts[(i + 1) % pts.count]
            let mid = midpoint(current, next)
            path.addQuadCurve(to: mid, control: current)
        }
        path.closeSubpath()
        return path
    }

    private static func midpoint(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
        CGPoint(x: (a.x + b.x) * 0.5, y: (a.y + b.y) * 0.5)
    }

    private static func samplePolar(count: Int, radii: (Double) -> (Double, Double)) -> [CGPoint] {
        (0..<count).map { i in
            let theta = (Double(i) / Double(count)) * 2.0 * .pi - .pi / 2.0
            let (rx, ry) = radii(theta)
            return CGPoint(x: cos(theta) * rx, y: sin(theta) * ry)
        }
    }

    private static func sampleCapsule(halfWidth: CGFloat, halfHeight: CGFloat, count: Int) -> [CGPoint] {
        let r = halfHeight
        let straight = max(0.05, halfWidth - r)
        var pts: [CGPoint] = []
        let arcSamples = max(12, count / 3)
        let lineSamples = max(6, count / 6)

        // Top straight left -> right
        for i in 0..<lineSamples {
            let t = CGFloat(i) / CGFloat(lineSamples)
            pts.append(CGPoint(x: -straight + t * 2 * straight, y: -r))
        }
        // Right semicircle top -> bottom
        for i in 0..<arcSamples {
            let t = Double(i) / Double(arcSamples)
            let a = -Double.pi / 2.0 + t * Double.pi
            pts.append(CGPoint(x: straight + CGFloat(cos(a)) * r, y: CGFloat(sin(a)) * r))
        }
        // Bottom straight right -> left
        for i in 0..<lineSamples {
            let t = CGFloat(i) / CGFloat(lineSamples)
            pts.append(CGPoint(x: straight - t * 2 * straight, y: r))
        }
        // Left semicircle bottom -> top
        for i in 0..<arcSamples {
            let t = Double(i) / Double(arcSamples)
            let a = Double.pi / 2.0 + t * Double.pi
            pts.append(CGPoint(x: -straight + CGFloat(cos(a)) * r, y: CGFloat(sin(a)) * r))
        }
        return pts
    }

    private static func roundedPolygon(
        vertices: [CGPoint],
        cornerRadius: CGFloat,
        samplesPerEdge: Int,
        samplesPerCorner: Int
    ) -> [CGPoint] {
        let n = vertices.count
        guard n >= 3 else { return vertices }

        var starts: [CGPoint] = []
        var ends: [CGPoint] = []

        for i in 0..<n {
            let prev = vertices[(i - 1 + n) % n]
            let curr = vertices[i]
            let next = vertices[(i + 1) % n]

            let v1 = CGPoint(x: prev.x - curr.x, y: prev.y - curr.y)
            let v2 = CGPoint(x: next.x - curr.x, y: next.y - curr.y)
            let len1 = hypot(v1.x, v1.y)
            let len2 = hypot(v2.x, v2.y)

            let trim = min(cornerRadius, len1 * 0.44, len2 * 0.44)
            let u1 = CGPoint(x: v1.x / max(len1, 0.001), y: v1.y / max(len1, 0.001))
            let u2 = CGPoint(x: v2.x / max(len2, 0.001), y: v2.y / max(len2, 0.001))

            starts.append(CGPoint(x: curr.x + u1.x * trim, y: curr.y + u1.y * trim))
            ends.append(CGPoint(x: curr.x + u2.x * trim, y: curr.y + u2.y * trim))
        }

        var result: [CGPoint] = []
        for i in 0..<n {
            let a = starts[i]
            let c = vertices[i]
            let b = ends[i]

            for s in 0..<samplesPerCorner {
                let t = CGFloat(s) / CGFloat(samplesPerCorner)
                let inv = 1.0 - t
                let x = inv * inv * a.x + 2 * inv * t * c.x + t * t * b.x
                let y = inv * inv * a.y + 2 * inv * t * c.y + t * t * b.y
                result.append(CGPoint(x: x, y: y))
            }

            let nextStart = starts[(i + 1) % n]
            for s in 0..<samplesPerEdge {
                let t = CGFloat(s) / CGFloat(samplesPerEdge)
                let x = b.x + (nextStart.x - b.x) * t
                let y = b.y + (nextStart.y - b.y) * t
                result.append(CGPoint(x: x, y: y))
            }
        }
        return result
    }

    private static func sampleGhost() -> [CGPoint] {
        var pts: [CGPoint] = []
        // Dome top from left (-0.76, -0.10) over top (0, -0.88) to right (0.76, -0.10)
        for i in 0...36 {
            let t = Double(i) / 36.0
            let angle = Double.pi + t * Double.pi
            pts.append(CGPoint(x: cos(angle) * 0.78, y: -0.10 + sin(angle) * 0.78))
        }
        // Right side down
        for i in 1...12 {
            let t = CGFloat(i) / 12.0
            pts.append(CGPoint(x: 0.78 + t * 0.04, y: -0.10 + t * 0.80))
        }
        // Wavy bottom from right to left (3 cute soft feet)
        for i in 1...30 {
            let t = Double(i) / 30.0
            let x = 0.82 - t * 1.64
            let wave = sin(t * 3.0 * .pi)
            let y = 0.70 + abs(wave) * 0.16 - 0.04
            pts.append(CGPoint(x: x, y: y))
        }
        // Left side up
        for i in 1..<12 {
            let t = CGFloat(i) / 12.0
            pts.append(CGPoint(x: -0.82 + t * 0.04, y: 0.70 - t * 0.80))
        }
        return pts
    }

    private static func sampleJellyfish() -> [CGPoint] {
        var pts: [CGPoint] = []
        // Wide umbrella dome from left to right
        for i in 0...40 {
            let t = Double(i) / 40.0
            let angle = Double.pi + t * Double.pi
            pts.append(CGPoint(x: cos(angle) * 0.94, y: 0.24 + sin(angle) * 0.84))
        }
        // Cute 5-scallop ruffled bottom from right to left
        for i in 1..<36 {
            let t = Double(i) / 36.0
            let x = 0.94 - t * 1.88
            let wave = abs(sin(t * 5.0 * .pi))
            let y = 0.32 + wave * 0.24
            pts.append(CGPoint(x: x, y: y))
        }
        return pts
    }

    private static func sampleOctopus() -> [CGPoint] {
        var pts: [CGPoint] = []
        // Round plush head from left cheek around top to right cheek
        for i in 0...40 {
            let t = Double(i) / 40.0
            let angle = 0.88 * Double.pi + t * 1.24 * Double.pi
            pts.append(CGPoint(x: cos(angle) * 0.76, y: -0.14 + sin(angle) * 0.72))
        }
        // Flare into 4 chubby tentacles along the bottom (right -> left)
        let tentacleCount = 4.0
        for i in 1..<48 {
            let t = Double(i) / 48.0
            let x = 0.92 - t * 1.84
            let arch = sin(t * Double.pi) // slightly deeper in the middle
            let legs = pow(abs(sin(t * tentacleCount * .pi)), 0.75)
            let y = 0.34 + arch * 0.10 + legs * 0.44
            pts.append(CGPoint(x: x, y: y))
        }
        return pts
    }

    private static func ensureClockwise(_ pts: [CGPoint]) -> [CGPoint] {
        guard pts.count >= 3 else { return pts }
        var area: CGFloat = 0
        for i in 0..<pts.count {
            let a = pts[i]
            let b = pts[(i + 1) % pts.count]
            area += (b.x - a.x) * (b.y + a.y)
        }
        // In screen coordinates (+x right, +y down), clockwise loops yield negative shoelace sum.
        return area <= 0 ? pts : pts.reversed()
    }
}

struct AvatarVectorShape: Shape {
    let shape: AvatarShape

    func path(in rect: CGRect) -> Path {
        AvatarContourBuilder.path(for: shape, in: rect)
    }
}

// MARK: - Procedural Plush + Flat Avatar View

struct ProceduralAvatarView: View {
    let spec: AvatarSpec
    var size: CGFloat = 52
    var showAmbientGlow: Bool = false
    var isAnimated: Bool = false

    @State private var floatPhase = false

    private var baseColor: Color { spec.color.color }
    private var highlightColor: Color { baseColor.adjustedBrightness(by: 0.24) }
    private var deepShadowColor: Color { baseColor.adjustedBrightness(by: -0.26) }

    var body: some View {
        ZStack {
            if showAmbientGlow {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                baseColor.opacity(0.45),
                                baseColor.opacity(0.16),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: size * 0.12,
                            endRadius: size * 1.15
                        )
                    )
                    .frame(width: size * 2.25, height: size * 2.25)
                    .blur(radius: size * 0.14)
                    .scaleEffect(floatPhase ? 1.05 : 0.96)
            }

            avatarBody
                .frame(width: size, height: size)
                .offset(y: isAnimated ? (floatPhase ? -3.5 : 3.5) : 0)
                .scaleEffect(isAnimated ? (floatPhase ? 1.02 : 0.99) : 1.0)
        }
        .frame(width: size, height: size)
        .onAppear {
            guard isAnimated else { return }
            withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) {
                floatPhase = true
            }
        }
    }

    @ViewBuilder
    private var avatarBody: some View {
        ZStack {
            if spec.style == .plush {
                plushCanvasLayer
            } else {
                flatVectorLayer
            }

            AvatarEyesView(
                eyeStyle: spec.eyes,
                size: size * spec.shape.eyeScale,
                isPlush: spec.style == .plush
            )
            .offset(y: size * spec.shape.eyeOffsetYRatio)
        }
        .drawingGroup(opaque: false)
    }

    private var flatVectorLayer: some View {
        let shape = AvatarVectorShape(shape: spec.shape)
        return shape
            .fill(
                LinearGradient(
                    colors: [
                        baseColor.adjustedBrightness(by: 0.10),
                        baseColor,
                        baseColor.adjustedBrightness(by: -0.10)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                shape
                    .stroke(Color.white.opacity(0.22), lineWidth: max(0.8, size * 0.018))
            )
            .shadow(color: baseColor.opacity(0.28), radius: size * 0.10, x: 0, y: size * 0.05)
    }

    private var plushCanvasLayer: some View {
        Canvas(opaque: false, rendersAsynchronously: false) { context, canvasSize in
            let rect = CGRect(origin: .zero, size: canvasSize)
            let contour = AvatarContourBuilder.points(for: spec.shape, in: rect, count: 96)
            let bodyPath = AvatarContourBuilder.path(for: spec.shape, in: rect)

            let seed = UInt64(abs(spec.shape.rawValue.hashValue &+ spec.color.rawValue.hashValue &* 31))
            var rng = SeededRNG(seed: seed)

            // 1. Soft colored shadow halo behind plush silhouette
            context.drawLayer { layerCtx in
                layerCtx.addFilter(.blur(radius: max(1.5, canvasSize.width * 0.045)))
                layerCtx.fill(bodyPath, with: .color(deepShadowColor.opacity(0.55)))
            }

            // 2. Outer fuzzy edge fur tufts radiating along the perimeter normal
            let tuftPasses = canvasSize.width >= 80 ? 2 : 1
            let hairLengthBase = canvasSize.width * 0.055
            let strokeWidth = max(0.75, canvasSize.width * 0.015)

            for pass in 0..<tuftPasses {
                let step = canvasSize.width < 46 ? 2 : 1
                var i = 0
                while i < contour.count {
                    let prev = contour[(i - 1 + contour.count) % contour.count]
                    let curr = contour[i]
                    let next = contour[(i + 1) % contour.count]

                    let tx = next.x - prev.x
                    let ty = next.y - prev.y
                    let tLen = max(0.001, hypot(tx, ty))
                    // Outward normal for clockwise contour in screen coords
                    let nx = ty / tLen
                    let ny = -tx / tLen

                    // Lighting factor from top-left (-0.6, -0.8)
                    let lightDot = nx * (-0.55) + ny * (-0.83)
                    let angleJitter = rng.nextRange(-0.48, 0.48)
                    let ca = CGFloat(cos(angleJitter))
                    let sa = CGFloat(sin(angleJitter))
                    let fx = nx * ca - ny * sa
                    let fy = nx * sa + ny * ca

                    let len = hairLengthBase * CGFloat(rng.nextRange(0.55, 1.35)) * (pass == 0 ? 1.0 : 0.72)
                    let start = CGPoint(x: curr.x - nx * canvasSize.width * 0.02, y: curr.y - ny * canvasSize.width * 0.02)
                    let end = CGPoint(x: curr.x + fx * len, y: curr.y + fy * len)

                    var hair = Path()
                    hair.move(to: start)
                    hair.addLine(to: end)

                    let tuftColor: Color
                    if lightDot > 0.25 {
                        tuftColor = highlightColor.opacity(pass == 0 ? 0.85 : 0.65)
                    } else if lightDot < -0.25 {
                        tuftColor = deepShadowColor.opacity(0.85)
                    } else {
                        tuftColor = baseColor.opacity(0.88)
                    }

                    context.stroke(
                        hair,
                        with: .color(tuftColor),
                        style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
                    )
                    i += step
                }
            }

            // 3. Base 3D plush pillow fill with radial volume shading
            let center = CGPoint(x: rect.midX - rect.width * 0.12, y: rect.midY - rect.height * 0.18)
            context.fill(
                bodyPath,
                with: .radialGradient(
                    Gradient(stops: [
                        .init(color: highlightColor, location: 0.0),
                        .init(color: baseColor, location: 0.56),
                        .init(color: deepShadowColor, location: 1.0)
                    ]),
                    center: center,
                    startRadius: rect.width * 0.04,
                    endRadius: rect.width * 0.66
                )
            )

            // 4. Clipped interior plush velvet micro-fibers
            context.drawLayer { innerCtx in
                innerCtx.clip(to: bodyPath)

                let fiberCount = canvasSize.width >= 90 ? 220 : (canvasSize.width >= 48 ? 90 : 42)
                let fiberLen = max(2.2, canvasSize.width * 0.055)
                let fiberWidth = max(0.65, canvasSize.width * 0.011)

                for _ in 0..<fiberCount {
                    let rx = CGFloat(rng.nextRange(0.10, 0.90)) * rect.width
                    let ry = CGFloat(rng.nextRange(0.10, 0.90)) * rect.height
                    let dxCenter = rx - rect.midX
                    let dyCenter = ry - rect.midY
                    let radialAngle = atan2(dyCenter, dxCenter) + CGFloat(rng.nextRange(-0.55, 0.55))

                    let l = fiberLen * CGFloat(rng.nextRange(0.55, 1.25))
                    let p1 = CGPoint(x: rx, y: ry)
                    let p2 = CGPoint(x: rx + cos(radialAngle) * l, y: ry + sin(radialAngle) * l)

                    var strokePath = Path()
                    strokePath.move(to: p1)
                    strokePath.addLine(to: p2)

                    let isLightFiber = rng.nextDouble() > 0.42
                    let fiberColor = isLightFiber
                        ? Color.white.opacity(rng.nextRange(0.08, 0.24))
                        : Color.black.opacity(rng.nextRange(0.06, 0.18))

                    innerCtx.stroke(
                        strokePath,
                        with: .color(fiberColor),
                        style: StrokeStyle(lineWidth: fiberWidth, lineCap: .round)
                    )
                }

                // Soft inner rim sheen on top-left for plush depth
                innerCtx.addFilter(.blur(radius: max(1.2, canvasSize.width * 0.03)))
                innerCtx.stroke(
                    bodyPath,
                    with: .linearGradient(
                        Gradient(colors: [
                            Color.white.opacity(0.38),
                            Color.clear,
                            Color.black.opacity(0.32)
                        ]),
                        startPoint: CGPoint(x: rect.minX, y: rect.minY),
                        endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
                    ),
                    lineWidth: max(2.0, canvasSize.width * 0.07)
                )
            }
        }
    }
}

// MARK: - 3D Button / Stitched Eyes Renderer

struct AvatarEyesView: View {
    let eyeStyle: AvatarEyeStyle
    let size: CGFloat
    let isPlush: Bool

    private var eyeFill: Color {
        isPlush ? Color(hex: 0xF7F1E8) : Color(hex: 0xFAF8F5)
    }

    private var eyeShadow: Color {
        Color.black.opacity(isPlush ? 0.34 : 0.18)
    }

    private var spacing: CGFloat { size * 0.145 }

    var body: some View {
        Group {
            switch eyeStyle {
            case .classic:
                HStack(spacing: spacing) {
                    pillEye(w: size * 0.095, h: size * 0.21)
                    pillEye(w: size * 0.095, h: size * 0.21)
                }

            case .tilted:
                HStack(spacing: spacing * 0.9) {
                    pillEye(w: size * 0.092, h: size * 0.21)
                        .rotationEffect(.degrees(-14))
                    pillEye(w: size * 0.092, h: size * 0.21)
                        .rotationEffect(.degrees(-14))
                }

            case .asymmetric:
                // Iconic quirky eyes from reference screenshot 3
                HStack(alignment: .center, spacing: spacing * 0.85) {
                    pillEye(w: size * 0.095, h: size * 0.23)
                        .rotationEffect(.degrees(-10))
                    pillEye(w: size * 0.092, h: size * 0.15)
                        .rotationEffect(.degrees(-54))
                        .offset(y: size * 0.02)
                }

            case .wide:
                HStack(spacing: spacing * 0.85) {
                    roundEye(diameter: size * 0.165)
                    roundEye(diameter: size * 0.165)
                }

            case .happy:
                HStack(spacing: spacing * 0.95) {
                    arcEye(flipped: false)
                    arcEye(flipped: false)
                }

            case .curious:
                HStack(spacing: spacing * 0.78) {
                    pupilEye(diameter: size * 0.19)
                    pupilEye(diameter: size * 0.19)
                }

            case .focused:
                HStack(spacing: spacing * 0.85) {
                    pillEye(w: size * 0.14, h: size * 0.09)
                        .rotationEffect(.degrees(18))
                    pillEye(w: size * 0.14, h: size * 0.09)
                        .rotationEffect(.degrees(-18))
                }

            case .sleepy:
                HStack(spacing: spacing * 0.95) {
                    arcEye(flipped: true)
                    arcEye(flipped: true)
                }

            case .wink:
                HStack(spacing: spacing * 0.9) {
                    pillEye(w: size * 0.095, h: size * 0.20)
                    arcEye(flipped: false)
                }

            case .sparkle:
                HStack(spacing: spacing * 0.75) {
                    FourPointStarShape()
                        .fill(eyeFill)
                        .frame(width: size * 0.18, height: size * 0.18)
                    FourPointStarShape()
                        .fill(eyeFill)
                        .frame(width: size * 0.18, height: size * 0.18)
                }

            case .chill:
                HStack(spacing: spacing * 0.95) {
                    Capsule()
                        .fill(eyeFill)
                        .frame(width: size * 0.15, height: max(2.2, size * 0.068))
                    Capsule()
                        .fill(eyeFill)
                        .frame(width: size * 0.15, height: max(2.2, size * 0.068))
                }

            case .surprised:
                HStack(spacing: spacing * 0.85) {
                    Capsule()
                        .fill(eyeFill)
                        .frame(width: size * 0.135, height: size * 0.235)
                    Capsule()
                        .fill(eyeFill)
                        .frame(width: size * 0.135, height: size * 0.235)
                }
            }
        }
        .shadow(color: eyeShadow, radius: max(0.8, size * 0.025), x: 0, y: max(0.6, size * 0.02))
    }

    private func pillEye(w: CGFloat, h: CGFloat) -> some View {
        Capsule()
            .fill(eyeFill)
            .frame(width: max(2.4, w), height: max(4.0, h))
    }

    private func roundEye(diameter: CGFloat) -> some View {
        Circle()
            .fill(eyeFill)
            .frame(width: max(4.0, diameter), height: max(4.0, diameter))
    }

    private func pupilEye(diameter: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(eyeFill)
                .frame(width: max(4.8, diameter), height: max(4.8, diameter))
            Circle()
                .fill(Color(hex: 0x161618))
                .frame(width: max(2.0, diameter * 0.44), height: max(2.0, diameter * 0.44))
                .offset(x: diameter * 0.10, y: -diameter * 0.08)
        }
    }

    private func arcEye(flipped: Bool) -> some View {
        EyeArcShape(flipped: flipped)
            .stroke(
                eyeFill,
                style: StrokeStyle(lineWidth: max(2.0, size * 0.065), lineCap: .round)
            )
            .frame(width: size * 0.15, height: size * 0.095)
    }
}

private struct EyeArcShape: Shape {
    let flipped: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        if flipped {
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX, y: rect.minY),
                control: CGPoint(x: rect.midX, y: rect.maxY + rect.height * 0.35)
            )
        } else {
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX, y: rect.maxY),
                control: CGPoint(x: rect.midX, y: rect.minY - rect.height * 0.35)
            )
        }
        return path
    }
}

private struct FourPointStarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let cx = rect.midX
        let cy = rect.midY
        let r = min(rect.width, rect.height) * 0.5
        let inner = r * 0.28

        var path = Path()
        path.move(to: CGPoint(x: cx, y: cy - r))
        path.addQuadCurve(to: CGPoint(x: cx + r, y: cy), control: CGPoint(x: cx + inner, y: cy - inner))
        path.addQuadCurve(to: CGPoint(x: cx, y: cy + r), control: CGPoint(x: cx + inner, y: cy + inner))
        path.addQuadCurve(to: CGPoint(x: cx - r, y: cy), control: CGPoint(x: cx - inner, y: cy + inner))
        path.addQuadCurve(to: CGPoint(x: cx, y: cy - r), control: CGPoint(x: cx - inner, y: cy - inner))
        path.closeSubpath()
        return path
    }
}
