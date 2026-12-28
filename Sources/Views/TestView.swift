import SwiftUI
import UIKit

struct Components {}

struct TestView: View {
    @EnvironmentObject private var model: AppModel

    enum Phase {
        case intro
        case playing
        case transition
        case finished
    }

    @State private var phase: Phase = .intro
    @State private var levelIndex = 0
    @State private var targetIndex = 0
    @State private var trials: [CalibrationTrial] = []
    @State private var aimYaw: Double = 0
    @State private var aimPitch: Double = 0
    @State private var targetYaw: Double = 0
    @State private var targetPitch: Double = 0
    @State private var targetSpawn = Date()
    @State private var lastDrag: CGSize = .zero
    @State private var feedback: String?
    @State private var feedbackGood = false
    @State private var transitionTask: Task<Void, Never>?
    @State private var showFirePulse = false

    private let halfYaw = 45.0
    private let halfPitch = 28.0
    private let hitRadius = 6.2

    private var levelCount: Int { CalibrationEngine.levelOffsets.count }
    private var targetsPerLevel: Int { CalibrationEngine.targetsPerLevel }

    var body: some View {
        ZStack {
            AppBackground()
            GeometryReader { geo in
                ZStack {
                    rangeCanvas(size: geo.size)
                    hud
                    if phase == .intro {
                        introOverlay
                    }
                    if phase == .transition {
                        transitionOverlay
                    }
                    if phase == .finished {
                        finishedOverlay
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .environment(\.layoutDirection, .leftToRight)
            }
        }
        .onDisappear {
            transitionTask?.cancel()
        }
    }

    // MARK: - Canvas

    private func rangeCanvas(size: CGSize) -> some View {
        Canvas { context, canvasSize in
            drawRangeBackground(in: &context, size: canvasSize)

            if phase == .playing || phase == .transition {
                let targetPoint = screenPoint(yaw: targetYaw, pitch: targetPitch, size: canvasSize)
                let scale = min(canvasSize.width / 390.0, 1.4)
                let rx = CGFloat(hitRadius / halfYaw) * canvasSize.width / 2
                let ry = CGFloat(hitRadius / halfPitch) * canvasSize.height / 2
                drawTarget(in: &context, at: targetPoint, rx: rx, ry: ry, scale: scale, pulse: targetSpawn.timeIntervalSinceNow)

                let aimPoint = screenPoint(yaw: aimYaw, pitch: aimPitch, size: canvasSize)
                drawCrosshair(in: &context, at: aimPoint, scale: scale)
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    guard phase == .playing else { return }
                    let dx = value.translation.width - lastDrag.width
                    let dy = value.translation.height - lastDrag.height
                    lastDrag = value.translation
                    let sx = halfYaw / Double(max(size.width / 2, 1))
                    let sy = halfPitch / Double(max(size.height / 2, 1))
                    let factor = exp(CalibrationEngine.levelOffsets[levelIndex])
                    aimYaw = min(halfYaw, max(-halfYaw, aimYaw + Double(dx) * sx * factor))
                    aimPitch = min(halfPitch, max(-halfPitch, aimPitch - Double(dy) * sy * factor))
                }
                .onEnded { _ in
                    lastDrag = .zero
                }
        )
    }

    private func screenPoint(yaw: Double, pitch: Double, size: CGSize) -> CGPoint {
        CGPoint(
            x: size.width / 2 + CGFloat(yaw / halfYaw) * size.width / 2,
            y: size.height / 2 - CGFloat(pitch / halfPitch) * size.height / 2
        )
    }

    private func drawRangeBackground(in context: inout GraphicsContext, size: CGSize) {
        let horizonY = size.height * 0.38
        // Sky
        context.fill(
            Path(CGRect(x: 0, y: 0, width: size.width, height: horizonY + 2)),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0x1B2A3A), Color(hex: 0x3E5468), Color(hex: 0x8A7A66)]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: horizonY)
            )
        )
        // Sun glow
        let sunCenter = CGPoint(x: size.width * 0.72, y: horizonY - 40)
        let sun = Path(ellipseIn: CGRect(x: sunCenter.x - 95, y: sunCenter.y - 95, width: 190, height: 190))
        context.fill(
            sun,
            with: .radialGradient(
                Gradient(colors: [Color(hex: 0xFFE0A8).opacity(0.6), .clear]),
                center: sunCenter,
                startRadius: 0,
                endRadius: 110
            )
        )
        // Distant hills
        var hills = Path()
        hills.move(to: CGPoint(x: 0, y: horizonY))
        hills.addCurve(to: CGPoint(x: size.width * 0.3, y: horizonY - 46), control1: CGPoint(x: size.width * 0.08, y: horizonY - 18), control2: CGPoint(x: size.width * 0.2, y: horizonY - 50))
        hills.addCurve(to: CGPoint(x: size.width * 0.62, y: horizonY - 16), control1: CGPoint(x: size.width * 0.42, y: horizonY - 40), control2: CGPoint(x: size.width * 0.5, y: horizonY - 10))
        hills.addCurve(to: CGPoint(x: size.width, y: horizonY - 52), control1: CGPoint(x: size.width * 0.78, y: horizonY - 26), control2: CGPoint(x: size.width * 0.88, y: horizonY - 58))
        hills.addLine(to: CGPoint(x: size.width, y: horizonY + 4))
        hills.addLine(to: CGPoint(x: 0, y: horizonY + 4))
        hills.closeSubpath()
        context.fill(hills, with: .color(Color(hex: 0x27323C)))

        // Ground
        context.fill(
            Path(CGRect(x: 0, y: horizonY, width: size.width, height: size.height - horizonY)),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0x5C5B3C), Color(hex: 0x3B4027), Color(hex: 0x23261A)]),
                startPoint: CGPoint(x: 0, y: horizonY),
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
        var horizon = Path()
        horizon.move(to: CGPoint(x: 0, y: horizonY))
        horizon.addLine(to: CGPoint(x: size.width, y: horizonY))
        context.stroke(horizon, with: .color(Palette.bone.opacity(0.18)), lineWidth: 1)

        // Perspective lane lines
        var lanes = Path()
        for i in -4...4 where i != 0 {
            let fraction = CGFloat(i) / 4.0
            lanes.move(to: CGPoint(x: size.width / 2 + fraction * size.width * 0.08, y: horizonY))
            lanes.addLine(to: CGPoint(x: size.width / 2 + fraction * size.width * 0.75, y: size.height))
        }
        context.stroke(lanes, with: .color(Palette.bone.opacity(0.07)), lineWidth: 1)
        for i in 1...5 {
            let t = CGFloat(i) / 6.0
            let y = horizonY + (size.height - horizonY) * t * t
            var band = Path()
            band.move(to: CGPoint(x: 0, y: y))
            band.addLine(to: CGPoint(x: size.width, y: y))
            context.stroke(band, with: .color(Palette.bone.opacity(0.05)), lineWidth: 1)
        }

        // Range props
        drawCrate(in: &context, rect: CGRect(x: 14, y: size.height - 118, width: 62, height: 56), color: Color(hex: 0x4E4A33))
        drawCrate(in: &context, rect: CGRect(x: size.width - 86, y: size.height - 108, width: 66, height: 52), color: Color(hex: 0x4A4631))
        drawBarrel(in: &context, center: CGPoint(x: 92, y: size.height - 56), scale: 0.9)
        drawBarrel(in: &context, center: CGPoint(x: size.width - 116, y: size.height - 46), scale: 0.85)

        // Ground vignette
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: [.clear, Color.black.opacity(0.38)]),
                startPoint: CGPoint(x: 0, y: size.height * 0.55),
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
    }

    private func drawCrate(in context: inout GraphicsContext, rect: CGRect, color: Color) {
        let path = Path(roundedRect: rect, cornerRadius: 6)
        context.fill(path, with: .color(color))
        context.stroke(path, with: .color(Palette.bone.opacity(0.18)), lineWidth: 1.5)
        var cross = Path()
        cross.move(to: CGPoint(x: rect.minX + 8, y: rect.midY))
        cross.addLine(to: CGPoint(x: rect.maxX - 8, y: rect.midY))
        cross.move(to: CGPoint(x: rect.midX, y: rect.minY + 8))
        cross.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - 8))
        context.stroke(cross, with: .color(Palette.bone.opacity(0.12)), lineWidth: 1.5)
    }

    private func drawBarrel(in context: inout GraphicsContext, center: CGPoint, scale: CGFloat) {
        let w: CGFloat = 40 * scale
        let h: CGFloat = 62 * scale
        let rect = CGRect(x: center.x - w / 2, y: center.y - h, width: w, height: h)
        let path = Path(roundedRect: rect, cornerRadius: w * 0.35)
        context.fill(path, with: .color(Color(hex: 0x6A2A24)))
        context.stroke(path, with: .color(Palette.bone.opacity(0.2)), lineWidth: 1.5)
        for fraction in [CGFloat(0.25), 0.55, 0.85] {
            var stripe = Path()
            let y = rect.minY + h * fraction
            stripe.move(to: CGPoint(x: rect.minX + 3, y: y))
            stripe.addLine(to: CGPoint(x: rect.maxX - 3, y: y))
            context.stroke(stripe, with: .color(Palette.bone.opacity(0.18)), lineWidth: 2)
        }
    }

    private func drawTarget(in context: inout GraphicsContext, at point: CGPoint, rx: CGFloat, ry: CGFloat, scale: CGFloat, pulse: Double) {
        let cx = point.x
        let cy = point.y
        // Ground shadow
        let shadow = Path(ellipseIn: CGRect(x: cx - rx * 1.5, y: cy + ry * 3.3, width: rx * 3.0, height: ry * 0.55))
        context.fill(shadow, with: .color(.black.opacity(0.4)))

        let jacket = Color(hex: 0x4F5C3C)
        let jacketDark = Color(hex: 0x3A442B)
        let pants = Color(hex: 0x525A44)
        let vest = Color(hex: 0x2F3524)
        let skin = Color(hex: 0xB88C6A)
        let boots = Color(hex: 0x1E1F1C)

        // Legs
        let legTop = cy + ry * 0.95
        let legBottom = cy + ry * 3.35
        let legW = rx * 0.62
        let leftLeg = CGRect(x: cx - rx * 0.72, y: legTop, width: legW, height: legBottom - legTop)
        let rightLeg = CGRect(x: cx + rx * 0.10, y: legTop, width: legW, height: legBottom - legTop)
        for leg in [leftLeg, rightLeg] {
            let path = Path(roundedRect: leg, cornerRadius: legW * 0.35)
            context.fill(path, with: .color(pants))
            context.stroke(path, with: .color(.black.opacity(0.35)), lineWidth: 1.5)
        }
        // Knee pads
        for kx in [cx - rx * 0.72 + legW / 2, cx + rx * 0.10 + legW / 2] {
            let knee = Path(ellipseIn: CGRect(x: kx - legW * 0.28, y: cy + ry * 2.05, width: legW * 0.56, height: legW * 0.42))
            context.fill(knee, with: .color(jacketDark))
        }
        // Boots
        for bx in [cx - rx * 0.80, cx + rx * 0.02] {
            let boot = Path(roundedRect: CGRect(x: bx, y: legBottom - ry * 0.18, width: legW * 1.12, height: ry * 0.52), cornerRadius: rx * 0.14)
            context.fill(boot, with: .color(boots))
        }
        // Arms
        let shoulderY = cy - ry * 0.85
        let armW = rx * 0.40
        let leftArm = CGRect(x: cx - rx * 1.32, y: shoulderY, width: armW, height: ry * 1.9)
        let rightArm = CGRect(x: cx + rx * 0.92, y: shoulderY, width: armW, height: ry * 1.9)
        for arm in [leftArm, rightArm] {
            let path = Path(roundedRect: arm, cornerRadius: armW * 0.45)
            context.fill(path, with: .color(jacketDark))
            context.stroke(path, with: .color(.black.opacity(0.3)), lineWidth: 1.2)
        }
        // Hands
        for hx in [cx - rx * 1.32 + armW / 2, cx + rx * 0.92 + armW / 2] {
            let hand = Path(ellipseIn: CGRect(x: hx - armW * 0.34, y: shoulderY + ry * 1.8, width: armW * 0.68, height: armW * 0.68))
            context.fill(hand, with: .color(Color(hex: 0x2A2C24)))
        }
        // Torso
        let torsoRect = CGRect(x: cx - rx * 0.96, y: cy - ry * 0.95, width: rx * 1.92, height: ry * 2.05)
        let torso = Path(roundedRect: torsoRect, cornerRadius: rx * 0.42)
        context.fill(torso, with: .color(jacket))
        context.stroke(torso, with: .color(.black.opacity(0.35)), lineWidth: 1.5)
        // Vest
        let vestRect = torsoRect.insetBy(dx: rx * 0.12, dy: ry * 0.10)
        let vestPath = Path(roundedRect: vestRect, cornerRadius: rx * 0.30)
        context.fill(vestPath, with: .color(vest))
        for px in [cx - rx * 0.48, cx + rx * 0.10] {
            let pouch = Path(roundedRect: CGRect(x: px, y: cy + ry * 0.18, width: rx * 0.38, height: ry * 0.42), cornerRadius: rx * 0.08)
            context.fill(pouch, with: .color(Color(hex: 0x1F2418)))
        }
        // Neck & head
        let neck = Path(roundedRect: CGRect(x: cx - rx * 0.16, y: cy - ry * 1.32, width: rx * 0.32, height: ry * 0.42), cornerRadius: rx * 0.1)
        context.fill(neck, with: .color(skin))
        let headR = rx * 0.44
        let headCenter = CGPoint(x: cx, y: cy - ry * 1.68)
        let head = Path(ellipseIn: CGRect(x: headCenter.x - headR, y: headCenter.y - headR, width: headR * 2, height: headR * 2))
        context.fill(head, with: .color(skin))
        context.stroke(head, with: .color(.black.opacity(0.35)), lineWidth: 1.2)
        // Helmet
        let helmetRect = CGRect(x: headCenter.x - headR * 1.08, y: headCenter.y - headR * 1.12, width: headR * 2.16, height: headR * 1.35)
        let helmet = Path(ellipseIn: helmetRect)
        context.fill(helmet, with: .color(jacketDark))
        context.stroke(helmet, with: .color(.black.opacity(0.4)), lineWidth: 1.2)
        var band = Path()
        band.move(to: CGPoint(x: headCenter.x - headR, y: headCenter.y - headR * 0.15))
        band.addLine(to: CGPoint(x: headCenter.x + headR, y: headCenter.y - headR * 0.15))
        context.stroke(band, with: .color(.black.opacity(0.45)), lineWidth: 2)
        // Rifle silhouette across chest
        var rifle = Path()
        rifle.move(to: CGPoint(x: cx - rx * 1.15, y: cy + ry * 0.18))
        rifle.addLine(to: CGPoint(x: cx + rx * 1.05, y: cy - ry * 0.35))
        context.stroke(rifle, with: .color(Color(hex: 0x1A1B18)), style: StrokeStyle(lineWidth: rx * 0.16, lineCap: .round))

        // Distance tag (PUBG style)
        context.draw(
            Text("50m")
                .font(.system(size: 10 * scale, weight: .heavy, design: .rounded))
                .foregroundColor(Palette.bone),
            at: CGPoint(x: cx, y: cy - ry * 2.85)
        )

        // Hit-zone rings (elliptical because degree ranges differ)
        let outer = Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
        context.stroke(outer, with: .color(Palette.red), style: StrokeStyle(lineWidth: 2.5, dash: [7, 5]))
        let inner = Path(ellipseIn: CGRect(x: cx - rx * 0.18, y: cy - ry * 0.18, width: rx * 0.36, height: ry * 0.36))
        context.fill(inner, with: .color(Palette.red))

        // Corner brackets
        let bracket = rx * 1.42
        let b = ry * 1.48
        var corners = Path()
        for (sx, sy) in [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)] {
            let bx = cx + CGFloat(sx) * bracket
            let by = cy + CGFloat(sy) * b
            corners.move(to: CGPoint(x: bx - CGFloat(sx) * 12 * scale, y: by))
            corners.addLine(to: CGPoint(x: bx, y: by))
            corners.addLine(to: CGPoint(x: bx, y: by - CGFloat(sy) * 12 * scale))
        }
        context.stroke(corners, with: .color(Palette.bone.opacity(0.7)), lineWidth: 2.5 * scale)
        _ = pulse
    }

    private func drawCrosshair(in context: inout GraphicsContext, at point: CGPoint, scale: CGFloat) {
        let gap = 8 * scale
        let length = 20 * scale
        var lines = Path()
        lines.move(to: CGPoint(x: point.x - gap - length, y: point.y))
        lines.addLine(to: CGPoint(x: point.x - gap, y: point.y))
        lines.move(to: CGPoint(x: point.x + gap, y: point.y))
        lines.addLine(to: CGPoint(x: point.x + gap + length, y: point.y))
        lines.move(to: CGPoint(x: point.x, y: point.y - gap - length))
        lines.addLine(to: CGPoint(x: point.x, y: point.y - gap))
        lines.move(to: CGPoint(x: point.x, y: point.y + gap))
        lines.addLine(to: CGPoint(x: point.x, y: point.y + gap + length))
        context.stroke(lines, with: .color(Palette.bone), style: StrokeStyle(lineWidth: 3 * scale, lineCap: .round))
        let dot = Path(ellipseIn: CGRect(x: point.x - 2.5 * scale, y: point.y - 2.5 * scale, width: 5 * scale, height: 5 * scale))
        context.fill(dot, with: .color(Palette.red))
        let ring = Path(ellipseIn: CGRect(x: point.x - 13 * scale, y: point.y - 13 * scale, width: 26 * scale, height: 26 * scale))
        context.stroke(ring, with: .color(Palette.bone.opacity(0.28)), lineWidth: 1.5 * scale)
    }

    // MARK: - HUD

    private var hud: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button {
                    transitionTask?.cancel()
                    phase = .intro
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundColor(Palette.bone)
                        .frame(width: 40, height: 40)
                        .background(Palette.ink.opacity(0.65), in: Circle())
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        ForEach(0..<levelCount, id: \.self) { index in
                            Capsule()
                                .fill(index < levelIndex ? Palette.red : (index == levelIndex ? Palette.bone : Palette.bone.opacity(0.22)))
                                .frame(width: index == levelIndex ? 26 : 14, height: 6)
                        }
                    }
                    Text(phase == .playing ? "جولة \(levelIndex + 1) من \(levelCount) • هدف \(min(targetIndex + 1, targetsPerLevel)) من \(targetsPerLevel)" : "اختبار الحساسية")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundColor(Palette.bone.opacity(0.92))
                        .environment(\.layoutDirection, .rightToLeft)
                }
                Spacer(minLength: 0)
                if phase == .playing {
                    Text(feedback ?? "صوّب واضغط اضرب")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundColor(feedback == nil ? Palette.bone.opacity(0.75) : (feedbackGood ? Palette.green : Palette.red))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Palette.ink.opacity(0.55), in: Capsule())
                        .environment(\.layoutDirection, .rightToLeft)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)

            Spacer()

            if phase == .playing {
                VStack(spacing: 10) {
                    Text("اسحب في أي مكان لتحريك المؤشر")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Palette.bone.opacity(0.65))
                        .environment(\.layoutDirection, .rightToLeft)
                    Button {
                        fire()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [Palette.red, Palette.redDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 88, height: 88)
                                .shadow(color: Palette.red.opacity(0.55), radius: 18, y: 6)
                            Circle()
                                .stroke(Palette.bone.opacity(0.85), lineWidth: 3)
                                .frame(width: 88, height: 88)
                            VStack(spacing: 2) {
                                Image(systemName: "scope")
                                    .font(.system(size: 20, weight: .bold))
                                Text("اضرب")
                                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                            }
                            .foregroundColor(Palette.bone)
                        }
                    }
                    .buttonStyle(.plain)
                    .scaleEffect(showFirePulse ? 0.92 : 1.0)
                    .animation(.easeOut(duration: 0.12), value: showFirePulse)
                }
                .padding(.bottom, 18)
            }
        }
    }

    // MARK: - Overlays

    private var introOverlay: some View {
        ZStack {
            Color.black.opacity(0.62).ignoresSafeArea()
            Card(padding: 20, border: Palette.red.opacity(0.45)) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: "scope")
                            .foregroundColor(Palette.red)
                        Text("اختبار الحساسية")
                            .font(.system(size: 21, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.bone)
                        Spacer()
                        Tag(text: "18 هدف")
                    }
                    Text("هنعرض عليك أهداف واحد ورا التاني. حرّك المؤشر بالسحب على الشاشة، صوّب جوّه الدايرة الحمراء، واضغط «اضرب» بأسرع ما تقدر.")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundColor(Palette.bone.opacity(0.9))
                        .environment(\.layoutDirection, .rightToLeft)
                        .fixedSize(horizontal: false, vertical: true)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "scope")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Palette.gold)
                            Text("هتظبط: \(model.settings.activeScopesTitle)")
                                .font(.system(size: 12.5, weight: .heavy, design: .rounded))
                                .foregroundColor(Palette.gold)
                                .environment(\.layoutDirection, .rightToLeft)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Palette.gold.opacity(0.1), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        bullet("3 جولات بسرعات مختلفة — من غير ما نقولك على أنهي واحدة، عشان منأثرش عليك.")
                        bullet("كل جولة 6 أهداف. بنقيس الوقت لكل إصابة ودقة التصويب.")
                        bullet("امسك الموبايل زي ما بتمسكه في اللعب وخد وقتك في التصويب.")
                    }
                    BigButton(title: "ابدأ الاختبار", subtitle: "اضغط لما تكون جاهز", systemImage: "play.fill", style: .primary) {
                        startTest()
                    }
                }
            }
            .padding(.horizontal, 20)
            .frame(maxWidth: 420)
        }
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(Palette.red)
                .frame(width: 6, height: 6)
                .padding(.top, 6)
            Text(text)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundColor(Palette.muted)
                .environment(\.layoutDirection, .rightToLeft)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var transitionOverlay: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack(spacing: 10) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(Palette.red)
                Text("السرعة اتغيرت — كمّل!")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.bone)
                Text("الجولة \(levelIndex + 2) من \(levelCount)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Palette.muted)
            }
            .padding(24)
            .background(Palette.ink.opacity(0.85), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .environment(\.layoutDirection, .rightToLeft)
        }
    }

    private var finishedOverlay: some View {
        let hits = trials.filter { $0.hit }.count
        let total = max(trials.count, 1)
        let avgTime = trials.isEmpty ? 0 : trials.map { $0.timeMs }.reduce(0, +) / Double(trials.count)
        return ZStack {
            Color.black.opacity(0.62).ignoresSafeArea()
            Card(padding: 20, border: Palette.red.opacity(0.45)) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundColor(Palette.green)
                        Text("خلصت الاختبار!")
                            .font(.system(size: 21, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.bone)
                        Spacer()
                    }
                    HStack(spacing: 10) {
                        statBox(value: "\(hits)/\(total)", title: "أهداف مصابة")
                        statBox(value: String(format: "%.0f ms", avgTime), title: "متوسط الوقت")
                        statBox(value: "\(Int((Double(hits) / Double(total) * 100).rounded()))%", title: "الدقة")
                    }
                    .environment(\.layoutDirection, .rightToLeft)
                    if let result = model.result {
                        Text(result.headline)
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.gold)
                            .environment(\.layoutDirection, .rightToLeft)
                    }
                    BigButton(title: "شوف النتيجة الكاملة", subtitle: "نسبة النجاح والأرقام المقترحة لكل منظار", systemImage: "chart.bar.fill", style: .primary) {
                        phase = .intro
                        model.selectedTab = 3
                    }
                    BigButton(title: "إعادة الاختبار", systemImage: "arrow.counterclockwise", style: .dark) {
                        startTest()
                    }
                }
            }
            .padding(.horizontal, 20)
            .frame(maxWidth: 420)
        }
    }

    private func statBox(value: String, title: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .foregroundColor(Palette.bone)
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Palette.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Palette.soft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Logic

    private func startTest() {
        trials = []
        levelIndex = 0
        targetIndex = 0
        aimYaw = 0
        aimPitch = 0
        feedback = nil
        phase = .playing
        spawnTarget()
    }

    private func spawnTarget() {
        var yaw = 0.0
        var pitch = 0.0
        for _ in 0..<24 {
            yaw = Double.random(in: -30...30)
            pitch = Double.random(in: -17...17)
            if hypot(yaw - aimYaw, pitch - aimPitch) >= 18 { break }
        }
        targetYaw = yaw
        targetPitch = pitch
        targetSpawn = Date()
    }

    private func fire() {
        guard phase == .playing else { return }
        let dx = aimYaw - targetYaw
        let dy = aimPitch - targetPitch
        let error = hypot(dx, dy)
        let hit = error <= hitRadius
        let time = max(0, Date().timeIntervalSince(targetSpawn) * 1000.0)
        trials.append(CalibrationTrial(
            levelIndex: levelIndex,
            multiplier: CalibrationEngine.levelOffsets[levelIndex],
            timeMs: time,
            errorDeg: error,
            hit: hit
        ))

        let haptic = UINotificationFeedbackGenerator()
        haptic.notificationOccurred(hit ? .success : .error)
        feedback = hit ? "إصابة ✓" : "خطأ"
        feedbackGood = hit
        showFirePulse = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            showFirePulse = false
        }

        targetIndex += 1
        if targetIndex >= targetsPerLevel {
            advanceLevel()
        } else {
            spawnTarget()
            clearFeedbackLater()
        }
    }

    private func clearFeedbackLater() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            if phase == .playing {
                feedback = nil
            }
        }
    }

    private func advanceLevel() {
        feedback = nil
        if levelIndex + 1 < levelCount {
            phase = .transition
            targetIndex = 0
            transitionTask?.cancel()
            transitionTask = Task {
                try? await Task.sleep(nanoseconds: 950_000_000)
                if Task.isCancelled { return }
                await MainActor.run {
                    levelIndex += 1
                    aimYaw = 0
                    aimPitch = 0
                    lastDrag = .zero
                    spawnTarget()
                    phase = .playing
                }
            }
        } else {
            phase = .finished
            _ = model.finishTest(trials: trials)
        }
    }
}
