import SwiftUI
import UIKit

/// Animation inputs for the player character.
struct PlayerAnimation {
    var time: Double = 0
    var lookYaw: Double = 0      // normalized -1...1
    var lookPitch: Double = 0    // normalized -1...1
    var move: Double = 0         // 0...1 input activity (walk/strafe cycle)
    var strafe: Double = 0       // -1...1 lateral input
    var recoil: Double = 0       // 0...1 decaying shot impulse
    var firing: Bool = false
}

/// World / environment / effects drawing (Canvas only, no external assets).
/// Characters live in EnemyArt.swift, TPPArt.swift and FPPArt.swift.
enum SceneArt {
    // MARK: - Shared helpers

    static func rand01(_ n: Double) -> Double {
        let v = sin(n * 12.9898 + 78.233) * 43758.5453
        return v - floor(v)
    }

    // MARK: - Sky / world background

    static func drawSkyAndGround(in context: inout GraphicsContext, size: CGSize, cameraYaw: Double, cameraPitch: Double, halfYaw: Double, halfPitch: Double, accent: Color = Palette.red, time: Double = 0) {
        let hy = horizonY(size: size, cameraPitch: cameraPitch, halfPitch: halfPitch)
        // Sky gradient
        context.fill(
            Path(CGRect(x: 0, y: 0, width: size.width, height: size.height)),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0x14202C), Color(hex: 0x2E4558), Color(hex: 0x6F8394), Color(hex: 0xB6A58F)]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: max(hy, 1))
            )
        )
        // Sun / dust glow
        let sunX = size.width * (0.70 - CGFloat(cameraYaw / halfYaw) * 0.30)
        let sunY = hy - size.height * 0.14
        let sunCenter = CGPoint(x: sunX, y: sunY)
        context.fill(
            Path(ellipseIn: CGRect(x: sunCenter.x - 170, y: sunCenter.y - 170, width: 340, height: 340)),
            with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE7C2).opacity(0.62), Color(hex: 0xFFD9A0).opacity(0.16), .clear]), center: sunCenter, startRadius: 0, endRadius: 175)
        )
        context.fill(
            Path(ellipseIn: CGRect(x: sunCenter.x - 26, y: sunCenter.y - 26, width: 52, height: 52)),
            with: .color(Color(hex: 0xFFF4DC).opacity(0.95))
        )
        // Clouds (slow drift + parallax)
        let drift = CGFloat(sin(time * 0.06)) * 26
        let cloudShift = CGFloat(cameraYaw / halfYaw) * 22
        cloud(in: &context, center: CGPoint(x: size.width * 0.18 + drift - cloudShift, y: hy * 0.30), scale: 1.05, opacity: 0.22)
        cloud(in: &context, center: CGPoint(x: size.width * 0.80 - drift * 0.7 - cloudShift * 1.4, y: hy * 0.22), scale: 0.85, opacity: 0.17)
        cloud(in: &context, center: CGPoint(x: size.width * 0.52 + drift * 0.4 - cloudShift * 0.8, y: hy * 0.12), scale: 0.62, opacity: 0.13)

        // Far ridges with atmospheric perspective
        let shift = CGFloat(cameraYaw / halfYaw) * size.width * 0.14
        var far = Path()
        far.move(to: CGPoint(x: -12, y: hy + 4))
        far.addCurve(to: CGPoint(x: size.width * 0.24 - shift * 0.4, y: hy - size.height * 0.125), control1: CGPoint(x: size.width * 0.06 - shift * 0.3, y: hy - size.height * 0.035), control2: CGPoint(x: size.width * 0.16 - shift * 0.4, y: hy - size.height * 0.145))
        far.addCurve(to: CGPoint(x: size.width * 0.54 - shift * 0.3, y: hy - size.height * 0.04), control1: CGPoint(x: size.width * 0.38 - shift * 0.3, y: hy - size.height * 0.10), control2: CGPoint(x: size.width * 0.46 - shift * 0.3, y: hy - size.height * 0.022))
        far.addCurve(to: CGPoint(x: size.width * 0.87 - shift * 0.2, y: hy - size.height * 0.13), control1: CGPoint(x: size.width * 0.70 - shift * 0.2, y: hy - size.height * 0.055), control2: CGPoint(x: size.width * 0.80 - shift * 0.2, y: hy - size.height * 0.145))
        far.addCurve(to: CGPoint(x: size.width + 12, y: hy - size.height * 0.055), control1: CGPoint(x: size.width * 0.94 - shift * 0.1, y: hy - size.height * 0.10), control2: CGPoint(x: size.width * 0.98, y: hy - size.height * 0.065))
        far.addLine(to: CGPoint(x: size.width + 12, y: hy + 6))
        far.closeSubpath()
        context.fill(far, with: .linearGradient(Gradient(colors: [Color(hex: 0x5D7186).opacity(0.92), Color(hex: 0x8A9AA8).opacity(0.9)]), startPoint: CGPoint(x: 0, y: hy - size.height * 0.14), endPoint: CGPoint(x: 0, y: hy + 4)))

        var hill = Path()
        hill.move(to: CGPoint(x: -12, y: hy + 4))
        hill.addCurve(to: CGPoint(x: size.width * 0.30 - shift * 0.5, y: hy - size.height * 0.06), control1: CGPoint(x: size.width * 0.10 - shift * 0.4, y: hy - size.height * 0.02), control2: CGPoint(x: size.width * 0.22 - shift * 0.5, y: hy - size.height * 0.075))
        hill.addCurve(to: CGPoint(x: size.width * 0.62 - shift * 0.4, y: hy - size.height * 0.025), control1: CGPoint(x: size.width * 0.45 - shift * 0.4, y: hy - size.height * 0.055), control2: CGPoint(x: size.width * 0.56 - shift * 0.4, y: hy - size.height * 0.015))
        hill.addCurve(to: CGPoint(x: size.width + 12, y: hy - size.height * 0.055), control1: CGPoint(x: size.width * 0.80 - shift * 0.2, y: hy - size.height * 0.035), control2: CGPoint(x: size.width * 0.92 - shift * 0.2, y: hy - size.height * 0.065))
        hill.addLine(to: CGPoint(x: size.width + 12, y: hy + 6))
        hill.closeSubpath()
        context.fill(hill, with: .linearGradient(Gradient(colors: [Color(hex: 0x3D523F), Color(hex: 0x2E4032)]), startPoint: CGPoint(x: 0, y: hy - size.height * 0.075), endPoint: CGPoint(x: 0, y: hy + 4)))

        // Ground with warm tint and depth gradient
        context.fill(
            Path(CGRect(x: 0, y: hy, width: size.width, height: size.height - hy + 2)),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0x9C946E).opacity(0.96), Color(hex: 0x636848), Color(hex: 0x343A26), Color(hex: 0x1E2216)]),
                startPoint: CGPoint(x: 0, y: hy),
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
        // Haze at horizon
        context.fill(
            Path(CGRect(x: 0, y: hy - 2, width: size.width, height: size.height * 0.10)),
            with: .linearGradient(Gradient(colors: [Color(hex: 0xE8D9BE).opacity(0.30), .clear]), startPoint: CGPoint(x: 0, y: hy - 2), endPoint: CGPoint(x: 0, y: hy + size.height * 0.10))
        )
        // Road / dirt path
        var road = Path()
        road.move(to: CGPoint(x: size.width * 0.34 - shift * 0.1, y: hy))
        road.addLine(to: CGPoint(x: size.width * 0.48 - shift * 0.1, y: hy))
        road.addLine(to: CGPoint(x: size.width * 0.74, y: size.height))
        road.addLine(to: CGPoint(x: size.width * 0.24, y: size.height))
        road.closeSubpath()
        context.fill(road, with: .linearGradient(Gradient(colors: [Color(hex: 0xA79A7C).opacity(0.42), Color(hex: 0x7C735B).opacity(0.20)]), startPoint: CGPoint(x: 0, y: hy), endPoint: CGPoint(x: 0, y: size.height)))
        // Road ruts
        var ruts = Path()
        for f in [CGFloat(0.36), CGFloat(0.44)] {
            ruts.move(to: CGPoint(x: size.width * f, y: hy + 2))
            ruts.addLine(to: CGPoint(x: size.width * (f - 0.12) - (f - 0.4) * size.width * 0.1, y: size.height))
        }
        context.stroke(ruts, with: .color(Color(hex: 0x4A4636).opacity(0.35)), lineWidth: max(1.5, size.height * 0.006))

        // Ground lines / texture
        var groundLines = Path()
        for i in 0..<22 {
            let f = CGFloat(i) / 22.0
            let y = hy + (size.height - hy) * f * f
            groundLines.move(to: CGPoint(x: 0, y: y))
            groundLines.addLine(to: CGPoint(x: size.width, y: y))
        }
        context.stroke(groundLines, with: .color(.white.opacity(0.032)), lineWidth: 1)
        // Grass tufts
        var tufts = Path()
        for i in 0..<72 {
            let sx = Double((i * 37) % 100) / 100.0
            let depth = Double((i * 53) % 100) / 100.0
            let x = size.width * (CGFloat(sx) * 1.24 - 0.12) - shift * CGFloat(0.3 + depth * 0.5)
            let t = CGFloat(depth) * CGFloat(depth)
            let y = hy + (size.height - hy) * t * 0.98
            let len = 3 + t * 14
            tufts.move(to: CGPoint(x: x, y: y))
            tufts.addLine(to: CGPoint(x: x - 2 - t * 2, y: y - len))
            tufts.move(to: CGPoint(x: x, y: y))
            tufts.addLine(to: CGPoint(x: x + 3 + t * 2, y: y - len * 0.9))
        }
        context.stroke(tufts, with: .color(Color(hex: 0x3F4A2B).opacity(0.8)), lineWidth: 1.2)

        // Distant tree line + mid-ground props
        drawTreeLine(in: &context, size: size, hy: hy, shift: shift)
        drawProps(in: &context, size: size, hy: hy, shift: shift)

        // Floating dust motes
        for i in 0..<22 {
            let s1 = rand01(Double(i) * 3.1 + 1.0)
            let s2 = rand01(Double(i) * 7.7 + 2.0)
            let x = CGFloat(s1) * size.width + CGFloat(sin(time * 0.5 + s1 * 12.0)) * 26 - shift * 0.35
            let y = hy + (size.height - hy) * CGFloat(0.08 + s2 * 0.82) + CGFloat(sin(time * 1.2 + s1 * 9.0)) * 6
            let r = CGFloat(0.8 + s2 * 1.7)
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(Color(hex: 0xFFEDCB).opacity(0.07 + s1 * 0.08)))
        }

        // Vignette
        context.fill(
            Path(CGRect(x: 0, y: 0, width: size.width, height: size.height)),
            with: .radialGradient(
                Gradient(colors: [.clear, .clear, Color.black.opacity(accent == .clear ? 0.3 : 0.42)]),
                center: CGPoint(x: size.width / 2, y: size.height / 2),
                startRadius: 0,
                endRadius: max(size.width, size.height) * 0.72
            )
        )
        // Color grade: slight warm overlay
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0xFFC884).opacity(0.035)))
    }

    /// Backwards-compatible wrapper used by the training range.
    static func drawWorld(in context: inout GraphicsContext, size: CGSize, cameraYaw: Double, cameraPitch: Double, halfYaw: Double, halfPitch: Double, time: Double = 0) {
        drawSkyAndGround(in: &context, size: size, cameraYaw: cameraYaw, cameraPitch: cameraPitch, halfYaw: halfYaw, halfPitch: halfPitch, time: time)
    }

    /// Backwards-compatible muzzle flash helper for the training range.
    static func drawMuzzleFlash(in context: inout GraphicsContext, at point: CGPoint, scale: CGFloat, seed: Double) {
        muzzleFlashStar(in: &context, at: point, radius: 17 * scale, color: Color(hex: 0xFFD37A))
        muzzleFlashStar(in: &context, at: point, radius: 7 * scale, color: Color(hex: 0xFFF6D8))
    }

    static func horizonY(size: CGSize, cameraPitch: Double, halfPitch: Double) -> CGFloat {
        size.height * 0.44 + CGFloat(cameraPitch / halfPitch) * size.height * 0.15
    }

    static func screenPoint(yaw: Double, pitch: Double, cameraYaw: Double, cameraPitch: Double, size: CGSize, halfYaw: Double, halfPitch: Double) -> CGPoint {
        let hy = horizonY(size: size, cameraPitch: cameraPitch, halfPitch: halfPitch)
        let x = size.width / 2 + CGFloat((yaw - cameraYaw) / halfYaw) * size.width * 0.46
        let y = hy - CGFloat(pitch / halfPitch) * size.height * 0.32
        return CGPoint(x: x, y: y)
    }

    /// Approximate muzzle position in screen coordinates (for tracers).
    static func playerMuzzlePoint(size: CGSize, mode: String) -> CGPoint {
        if mode == "fpp" {
            return CGPoint(x: size.width * 0.60, y: size.height * 0.41)
        }
        let h = size.height * 0.84
        let s = h / 100.0
        let cx = size.width * 0.5 - h * 0.36
        let baseY = size.height + h * 0.14
        return CGPoint(x: cx + 29 * s, y: baseY - 83 * s)
    }

    static func muzzleFlashStar(in context: inout GraphicsContext, at point: CGPoint, radius: CGFloat, color: Color) {
        for i in 0..<8 {
            let angle = Double(i) * 45.0
            let rad = angle * .pi / 180.0 + 0.25
            var spike = Path()
            spike.move(to: CGPoint(x: point.x + CGFloat(cos(rad + 0.5)) * radius * 0.35, y: point.y + CGFloat(sin(rad + 0.5)) * radius * 0.35))
            spike.addLine(to: CGPoint(x: point.x + CGFloat(cos(rad)) * radius, y: point.y + CGFloat(sin(rad)) * radius))
            spike.addLine(to: CGPoint(x: point.x + CGFloat(cos(rad - 0.5)) * radius * 0.35, y: point.y + CGFloat(sin(rad - 0.5)) * radius * 0.35))
            spike.closeSubpath()
            context.fill(spike, with: .color(color))
        }
        context.fill(Path(ellipseIn: CGRect(x: point.x - radius * 0.34, y: point.y - radius * 0.34, width: radius * 0.68, height: radius * 0.68)), with: .color(Color(hex: 0xFFF6D8)))
    }

    // MARK: - Effects (tracer, hit burst)

    static func drawTracer(in ctx: inout GraphicsContext, from: CGPoint, to: CGPoint, progress: Double, scale: CGFloat) {
        guard progress > 0, progress < 1 else { return }
        let p = CGFloat(progress)
        let head = min(1, p * 1.55)
        let tail = max(0, head - 0.42)
        let hp = CGPoint(x: from.x + (to.x - from.x) * head, y: from.y + (to.y - from.y) * head)
        let tp = CGPoint(x: from.x + (to.x - from.x) * tail, y: from.y + (to.y - from.y) * tail)
        var path = Path()
        path.move(to: tp)
        path.addLine(to: hp)
        let alpha = 1 - Double(p) * 0.65
        ctx.stroke(path, with: .color(Color(hex: 0xFFE3A0).opacity(alpha * 0.32)), style: StrokeStyle(lineWidth: 5 * scale, lineCap: .round))
        ctx.stroke(path, with: .color(Color(hex: 0xFFF6DC).opacity(alpha * 0.9)), style: StrokeStyle(lineWidth: 1.8 * scale, lineCap: .round))
        if p < 0.3 {
            let g = CGFloat(1 - p / 0.3)
            let r = 12 * scale * g
            ctx.fill(Path(ellipseIn: CGRect(x: from.x - r, y: from.y - r, width: r * 2, height: r * 2)), with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE7B0).opacity(0.75), .clear]), center: from, startRadius: 0, endRadius: max(r, 1)))
        }
    }

    static func drawHitBurst(in ctx: inout GraphicsContext, at point: CGPoint, progress: Double, scale: CGFloat, seed: Double, isHead: Bool, dust: Bool = false) {
        guard progress > 0, progress < 1 else { return }
        let p = max(0, min(1, progress))
        let ease = 1 - pow(1 - p, 2.2)
        let fade = pow(1 - p, 1.4)
        let coreColor = dust ? Color(hex: 0xD9C8A0) : (isHead ? Color(hex: 0xFFE6A0) : Color(hex: 0xFFF0D0))
        let coreR = CGFloat((isHead ? 15.0 : 11.0) * Double(scale) * (0.5 + ease * 0.9))
        ctx.fill(
            Path(ellipseIn: CGRect(x: point.x - coreR, y: point.y - coreR, width: coreR * 2, height: coreR * 2)),
            with: .radialGradient(Gradient(colors: [coreColor.opacity(0.85 * fade), coreColor.opacity(0.18 * fade), .clear]), center: point, startRadius: 0, endRadius: coreR * 1.4)
        )
        let ringR = CGFloat((isHead ? 24.0 : 18.0) * Double(scale) * (0.35 + ease * 1.1))
        ctx.stroke(
            Path(ellipseIn: CGRect(x: point.x - ringR, y: point.y - ringR, width: ringR * 2, height: ringR * 2)),
            with: .color(coreColor.opacity(0.55 * fade)),
            lineWidth: max(1.0, 1.6 * scale * CGFloat(1 - p))
        )
        let count = dust ? 9 : 12
        for i in 0..<count {
            let ang = seed * 1.7 + Double(i) * 2.3999632
            let speed = (14.0 + rand01(seed + Double(i) * 2.13) * 30.0) * Double(scale)
            let dist = CGFloat(speed * ease)
            let px = point.x + CGFloat(cos(ang)) * dist
            let py = point.y + CGFloat(sin(ang)) * dist + CGFloat(ease * ease) * 16 * scale
            let r = max(0.6, CGFloat((1.0 + rand01(seed * 3.1 + Double(i)) * 2.2) * Double(scale) * (1 - p * 0.5)))
            let col: Color
            if dust {
                col = Color(hex: 0xCBB993).opacity(0.7 * fade)
            } else if i % 3 == 0 {
                col = Color(hex: 0xFFD9A0).opacity(0.9 * fade)
            } else if i % 3 == 1 {
                col = Color(hex: 0xB3181F).opacity(0.85 * fade)
            } else {
                col = Color(hex: 0x7E0F16).opacity(0.8 * fade)
            }
            ctx.fill(Path(ellipseIn: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)), with: .color(col))
        }
    }

    // MARK: - Crosshair, hit marker, floating damage, kill feed

    static func drawCrosshair(in context: inout GraphicsContext, at point: CGPoint, scale: CGFloat, color: Color = Palette.bone, spread: CGFloat = 1.0) {
        let gap = 8 * scale * spread
        let length = 13 * scale
        var lines = Path()
        lines.move(to: CGPoint(x: point.x - gap - length, y: point.y)); lines.addLine(to: CGPoint(x: point.x - gap, y: point.y))
        lines.move(to: CGPoint(x: point.x + gap, y: point.y)); lines.addLine(to: CGPoint(x: point.x + gap + length, y: point.y))
        lines.move(to: CGPoint(x: point.x, y: point.y - gap - length)); lines.addLine(to: CGPoint(x: point.x, y: point.y - gap))
        lines.move(to: CGPoint(x: point.x, y: point.y + gap)); lines.addLine(to: CGPoint(x: point.x, y: point.y + gap + length))
        context.stroke(lines, with: .color(.black.opacity(0.55)), style: StrokeStyle(lineWidth: 4.2 * scale, lineCap: .round))
        context.stroke(lines, with: .color(color), style: StrokeStyle(lineWidth: 2.4 * scale, lineCap: .round))
        let dotR = 1.9 * scale
        context.fill(Path(ellipseIn: CGRect(x: point.x - dotR, y: point.y - dotR, width: dotR * 2, height: dotR * 2)), with: .color(Palette.red))
        let ringR = 12 * scale
        context.stroke(Path(ellipseIn: CGRect(x: point.x - ringR, y: point.y - ringR, width: ringR * 2, height: ringR * 2)), with: .color(color.opacity(0.22)), lineWidth: 1.2 * scale)
    }

    /// PUBG-style X hit marker, fades in/out with `progress` 0...1.
    static func drawHitMarker(in context: inout GraphicsContext, at point: CGPoint, progress: Double, kill: Bool, scale: CGFloat) {
        guard progress > 0, progress < 1 else { return }
        let alpha = progress < 0.25 ? progress / 0.25 : 1.0 - (progress - 0.25) / 0.75
        let size = (kill ? 18.0 : 14.0) * Double(scale) * (1 + progress * 0.35)
        let gap = size * 0.35
        var mark = Path()
        for (sx, sy) in [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)] {
            mark.move(to: CGPoint(x: point.x + CGFloat(sx) * CGFloat(gap), y: point.y + CGFloat(sy) * CGFloat(gap)))
            mark.addLine(to: CGPoint(x: point.x + CGFloat(sx) * CGFloat(size), y: point.y + CGFloat(sy) * CGFloat(size)))
        }
        context.stroke(mark, with: .color(.black.opacity(0.6 * alpha)), style: StrokeStyle(lineWidth: 5 * scale, lineCap: .round))
        context.stroke(mark, with: .color((kill ? Color(hex: 0xFF3B3B) : Color.white).opacity(alpha)), style: StrokeStyle(lineWidth: 2.8 * scale, lineCap: .round))
    }

    static func drawDamageNumber(in context: inout GraphicsContext, at point: CGPoint, text: String, progress: Double, isHead: Bool, scale: CGFloat) {
        guard progress > 0, progress < 1 else { return }
        let alpha = progress < 0.7 ? 1.0 : max(0, 1.0 - (progress - 0.7) / 0.3)
        let rise = -CGFloat(progress * 46) * scale
        let pop = progress < 0.15 ? 1.35 - progress * 2.0 : 1.0
        let fontSize = CGFloat((isHead ? 25.0 : 19.0) * Double(scale) * pop)
        let color = isHead ? Color(hex: 0xFFD24A) : Color.white
        context.draw(
            Text(text)
                .font(.system(size: fontSize, weight: .black, design: .rounded))
                .foregroundColor(color.opacity(alpha)),
            at: CGPoint(x: point.x, y: point.y + rise)
        )
    }

    static func drawKillBanner(in context: inout GraphicsContext, size: CGSize, progress: Double, text: String, kill: Bool) {
        guard progress > 0, progress < 1 else { return }
        let alpha = progress < 0.15 ? progress / 0.15 : (progress > 0.75 ? max(0, 1 - (progress - 0.75) / 0.25) : 1.0)
        let y = size.height * 0.72 - CGFloat(progress) * 14
        context.draw(
            Text(text)
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundColor((kill ? Color(hex: 0xFF5A5A) : Palette.bone).opacity(alpha)),
            at: CGPoint(x: size.width / 2, y: y)
        )
    }

    // MARK: - Recoil pattern chart

    static func drawPattern(in context: inout GraphicsContext, size: CGSize, points: [CGPoint]) {
        guard !points.isEmpty else { return }
        let padX: CGFloat = 42
        let padY: CGFloat = 20
        let maxY = max(points.map { Double($0.y) }.max() ?? 1, 1)
        let maxAbsX = max(points.map { abs(Double($0.x)) }.max() ?? 1, 1)

        var grid = Path()
        for i in 0...4 {
            let y = padY + (size.height - padY * 2) * CGFloat(i) / 4
            grid.move(to: CGPoint(x: padX, y: y))
            grid.addLine(to: CGPoint(x: size.width - padX, y: y))
            let value = maxY * (1 - Double(i) / 4)
            context.draw(
                Text(String(format: "%.0f°", value))
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.muted),
                at: CGPoint(x: 20, y: y)
            )
        }
        grid.move(to: CGPoint(x: size.width / 2, y: padY))
        grid.addLine(to: CGPoint(x: size.width / 2, y: size.height - padY))
        context.stroke(grid, with: .color(Palette.bone.opacity(0.1)), lineWidth: 1)

        let plotW = size.width - padX * 2
        let plotH = size.height - padY * 2
        let scaleX = plotW / CGFloat(maxAbsX * 2.4)
        let scaleY = plotH / CGFloat(maxY * 1.12)

        func map(_ point: CGPoint) -> CGPoint {
            CGPoint(x: size.width / 2 + point.x * scaleX, y: size.height - padY - point.y * scaleY)
        }

        var line = Path()
        let mapped = points.map(map)
        if let first = mapped.first {
            line.move(to: first)
            for p in mapped.dropFirst() { line.addLine(to: p) }
        }
        context.stroke(line, with: .color(Palette.bone.opacity(0.5)), style: StrokeStyle(lineWidth: 2, lineJoin: .round))

        for (index, point) in mapped.enumerated() {
            let t = points.count > 1 ? Double(index) / Double(points.count - 1) : 0
            let color = Color(hex: 0xC3182A).blended(with: Palette.gold, fraction: t)
            let radius: CGFloat = index == 0 ? 6 : (index == points.count - 1 ? 5 : 3.6)
            context.fill(Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)), with: .color(color))
            if index == 0 || index == points.count - 1 || index % 5 == 0 {
                context.draw(
                    Text("\(index + 1)")
                        .font(.system(size: 9, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.bone.opacity(0.85)),
                    at: CGPoint(x: point.x + (index % 2 == 0 ? 10 : -10), y: point.y - 8)
                )
            }
        }
    }

    // MARK: - Private world helpers

    private static func cloud(in context: inout GraphicsContext, center: CGPoint, scale: CGFloat, opacity: Double) {
        for blob in [(-40.0, 6.0, 26.0), (-12.0, -4.0, 34.0), (22.0, 0.0, 30.0), (46.0, 8.0, 22.0)] {
            let rect = CGRect(x: center.x + CGFloat(blob.0) * scale - CGFloat(blob.2) * scale, y: center.y + CGFloat(blob.1) * scale - CGFloat(blob.2) * scale * 0.55, width: CGFloat(blob.2) * 2 * scale, height: CGFloat(blob.2) * 1.1 * scale)
            context.fill(Path(ellipseIn: rect), with: .color(Color.white.opacity(opacity)))
        }
    }

    private static func drawTreeLine(in context: inout GraphicsContext, size: CGSize, hy: CGFloat, shift: CGFloat) {
        let bases: [CGFloat] = [0.03, 0.09, 0.17, 0.27, 0.70, 0.76, 0.86, 0.94, 0.99]
        for (index, base) in bases.enumerated() {
            let x = size.width * base - shift * (0.25 + CGFloat(index % 3) * 0.06)
            let h = (index % 2 == 0 ? 46.0 : 35.0) * Double(size.height / 390.0)
            let baseY = hy + size.height * 0.035
            context.fill(Path(roundedRect: CGRect(x: x - 3, y: baseY - CGFloat(h), width: 6, height: CGFloat(h)), cornerRadius: 2), with: .color(Color(hex: 0x2F3B2A)))
            context.fill(Path(ellipseIn: CGRect(x: x - CGFloat(h) * 0.38, y: baseY - CGFloat(h) * 1.40, width: CGFloat(h) * 0.76, height: CGFloat(h) * 0.88)), with: .color(Color(hex: 0x33482A)))
            context.fill(Path(ellipseIn: CGRect(x: x - CGFloat(h) * 0.24, y: baseY - CGFloat(h) * 1.60, width: CGFloat(h) * 0.50, height: CGFloat(h) * 0.58)), with: .color(Color(hex: 0x3E5731)))
            context.fill(Path(ellipseIn: CGRect(x: x + CGFloat(h) * 0.04, y: baseY - CGFloat(h) * 1.22, width: CGFloat(h) * 0.42, height: CGFloat(h) * 0.55)), with: .color(Color(hex: 0x2E4227).opacity(0.85)))
        }
    }

    private static func drawProps(in ctx: inout GraphicsContext, size: CGSize, hy: CGFloat, shift: CGFloat) {
        let u = size.height / 390.0

        // Distant compound silhouette
        let buildings: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [(0.06, 70, 34, 0.06), (0.115, 40, 24, 0.08), (0.83, 86, 38, 0.07), (0.79, 34, 22, 0.09)]
        for (fx, w, h, ps) in buildings {
            let x = size.width * fx - shift * ps * 4
            let ww = w * u
            let hh = h * u
            let baseY = hy + size.height * 0.045
            let rect = CGRect(x: x - ww / 2, y: baseY - hh, width: ww, height: hh)
            ctx.fill(Path(rect), with: .color(Color(hex: 0x5A5A4A).opacity(0.75)))
            var roof = Path()
            roof.move(to: CGPoint(x: rect.minX - 3 * u, y: rect.minY))
            roof.addLine(to: CGPoint(x: rect.midX, y: rect.minY - 10 * u))
            roof.addLine(to: CGPoint(x: rect.maxX + 3 * u, y: rect.minY))
            roof.closeSubpath()
            ctx.fill(roof, with: .color(Color(hex: 0x6B4B3A).opacity(0.85)))
            for i in 0..<2 {
                let wx = rect.minX + rect.width * (0.24 + CGFloat(i) * 0.42)
                ctx.fill(Path(CGRect(x: wx, y: rect.minY + hh * 0.35, width: ww * 0.14, height: hh * 0.24)), with: .color(Color(hex: 0x23281F).opacity(0.8)))
            }
        }

        // Crate stacks
        drawCrate(in: &ctx, at: CGPoint(x: size.width * 0.155 - shift * 0.45, y: hy + size.height * 0.115), size: 30 * u)
        drawCrate(in: &ctx, at: CGPoint(x: size.width * 0.185 - shift * 0.48, y: hy + size.height * 0.125), size: 24 * u)
        drawCrate(in: &ctx, at: CGPoint(x: size.width * 0.86 - shift * 0.35, y: hy + size.height * 0.105), size: 32 * u)
        drawCrate(in: &ctx, at: CGPoint(x: size.width * 0.825 - shift * 0.33, y: hy + size.height * 0.092), size: 20 * u)

        // Sandbag barrier
        drawSandbags(in: &ctx, at: CGPoint(x: size.width * 0.72 - shift * 0.3, y: hy + size.height * 0.085), unit: u)

        // Barrels
        drawBarrel(in: &ctx, at: CGPoint(x: size.width * 0.235 - shift * 0.58, y: hy + size.height * 0.15), unit: u, color: Color(hex: 0x8A3F32))
        drawBarrel(in: &ctx, at: CGPoint(x: size.width * 0.755 - shift * 0.38, y: hy + size.height * 0.135), unit: u, color: Color(hex: 0x3F5A70))

        // Rocks and bushes
        let rocks: [(CGFloat, CGFloat, CGFloat)] = [(0.30, 0.09, 18), (0.66, 0.13, 24), (0.91, 0.16, 20), (0.44, 0.075, 12)]
        for (fx, dy, sz) in rocks {
            let c = CGPoint(x: size.width * fx - shift * 0.4, y: hy + size.height * dy)
            let r = sz * u
            var rock = Path()
            rock.move(to: CGPoint(x: c.x - r, y: c.y))
            rock.addLine(to: CGPoint(x: c.x - r * 0.72, y: c.y - r * 0.55))
            rock.addLine(to: CGPoint(x: c.x - r * 0.1, y: c.y - r * 0.8))
            rock.addLine(to: CGPoint(x: c.x + r * 0.55, y: c.y - r * 0.62))
            rock.addLine(to: CGPoint(x: c.x + r, y: c.y))
            rock.closeSubpath()
            ctx.fill(rock, with: .linearGradient(Gradient(colors: [Color(hex: 0x87806D), Color(hex: 0x4E4B3E)]), startPoint: CGPoint(x: c.x, y: c.y - r), endPoint: CGPoint(x: c.x, y: c.y)))
        }
        let bushes: [(CGFloat, CGFloat, CGFloat)] = [(0.255, 0.07, 1.0), (0.63, 0.06, 0.8), (0.89, 0.09, 1.2), (0.10, 0.10, 0.9), (0.52, 0.055, 0.65)]
        for (fx, dy, sc) in bushes {
            drawBush(in: &ctx, at: CGPoint(x: size.width * fx - shift * 0.45, y: hy + size.height * dy), scale: sc * u)
        }
    }

    private static func drawCrate(in ctx: inout GraphicsContext, at base: CGPoint, size: CGFloat) {
        let w = size
        let h = size * 0.78
        let rect = CGRect(x: base.x - w / 2, y: base.y - h, width: w, height: h)
        ctx.fill(Path(ellipseIn: CGRect(x: base.x - w * 0.55, y: base.y - h * 0.10, width: w * 1.1, height: h * 0.24)), with: .color(.black.opacity(0.28)))
        ctx.fill(Path(rect), with: .linearGradient(Gradient(colors: [Color(hex: 0x8A6A42), Color(hex: 0x5F472B)]), startPoint: CGPoint(x: rect.minX, y: rect.minY), endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
        var top = Path()
        top.move(to: CGPoint(x: rect.minX, y: rect.minY))
        top.addLine(to: CGPoint(x: rect.minX + w * 0.16, y: rect.minY - h * 0.20))
        top.addLine(to: CGPoint(x: rect.maxX - w * 0.06, y: rect.minY - h * 0.20))
        top.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        top.closeSubpath()
        ctx.fill(top, with: .color(Color(hex: 0xA88658)))
        for i in 1..<3 {
            let y = rect.minY + h * CGFloat(i) / 3
            ctx.fill(Path(CGRect(x: rect.minX, y: y - 1, width: w, height: 2)), with: .color(Color(hex: 0x3F2F1C).opacity(0.55)))
        }
        var brace = Path()
        brace.move(to: CGPoint(x: rect.minX + 2, y: rect.minY + 3))
        brace.addLine(to: CGPoint(x: rect.maxX - 2, y: rect.maxY - 3))
        ctx.stroke(brace, with: .color(Color(hex: 0x3F2F1C).opacity(0.5)), lineWidth: max(1.5, size * 0.08))
        ctx.stroke(Path(rect), with: .color(.black.opacity(0.35)), lineWidth: 1)
    }

    private static func drawSandbags(in ctx: inout GraphicsContext, at base: CGPoint, unit: CGFloat) {
        let bw = 26 * unit * 0.42
        let bh = 11 * unit * 0.42
        for row in 0..<3 {
            let count = 4 - row
            for i in 0..<count {
                let x = base.x - CGFloat(count) * bw / 2 + CGFloat(i) * bw + (row % 2 == 0 ? 0 : bw * 0.1)
                let y = base.y - CGFloat(row) * bh * 0.82
                let rect = CGRect(x: x, y: y - bh, width: bw * 0.96, height: bh * 0.9)
                ctx.fill(Path(roundedRect: rect, cornerRadius: bh * 0.42), with: .linearGradient(Gradient(colors: [Color(hex: 0x9C8E6B), Color(hex: 0x6D6247)]), startPoint: CGPoint(x: rect.minX, y: rect.minY), endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
                ctx.stroke(Path(roundedRect: rect, cornerRadius: bh * 0.42), with: .color(.black.opacity(0.28)), lineWidth: 1)
            }
        }
    }

    private static func drawBarrel(in ctx: inout GraphicsContext, at base: CGPoint, unit: CGFloat, color: Color) {
        let w = 15 * unit
        let h = 27 * unit
        ctx.fill(Path(ellipseIn: CGRect(x: base.x - w * 0.62, y: base.y - h * 0.08, width: w * 1.24, height: h * 0.18)), with: .color(.black.opacity(0.25)))
        let rect = CGRect(x: base.x - w / 2, y: base.y - h, width: w, height: h)
        ctx.fill(Path(roundedRect: rect, cornerRadius: w * 0.14), with: .linearGradient(Gradient(colors: [color.opacity(0.95), color.opacity(0.55), Color.black.opacity(0.5)]), startPoint: CGPoint(x: rect.minX, y: 0), endPoint: CGPoint(x: rect.maxX, y: 0)))
        for fy in [CGFloat(0.22), CGFloat(0.52), CGFloat(0.82)] {
            ctx.fill(Path(CGRect(x: rect.minX, y: rect.minY + h * fy, width: w, height: max(1.2, h * 0.04))), with: .color(.black.opacity(0.35)))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: rect.minX, y: rect.minY - w * 0.10, width: w, height: w * 0.30)), with: .color(color.opacity(0.8)))
        ctx.stroke(Path(ellipseIn: CGRect(x: rect.minX, y: rect.minY - w * 0.10, width: w, height: w * 0.30)), with: .color(.black.opacity(0.4)), lineWidth: 1)
    }

    private static func drawBush(in ctx: inout GraphicsContext, at base: CGPoint, scale: CGFloat) {
        let blobs: [(CGFloat, CGFloat, CGFloat)] = [(-12, -8, 12), (0, -14, 15), (13, -7, 11), (2, -5, 10), (-5, -11, 9)]
        for (dx, dy, r) in blobs {
            let rect = CGRect(x: base.x + dx * scale - r * scale, y: base.y + dy * scale - r * scale * 0.8, width: r * 2 * scale, height: r * 1.6 * scale)
            ctx.fill(Path(ellipseIn: rect), with: .color(Color(hex: 0x354A28).opacity(0.92)))
        }
        for (dx, dy, r) in blobs.prefix(3) {
            let rect = CGRect(x: base.x + dx * scale - r * scale * 0.6, y: base.y + dy * scale - r * scale * 0.7, width: r * 1.2 * scale, height: r * 0.9 * scale)
            ctx.fill(Path(ellipseIn: rect), with: .color(Color(hex: 0x4C6535).opacity(0.75)))
        }
    }
}

extension Color {
    func blended(with other: Color, fraction: Double) -> Color {
        let t = max(0, min(1, fraction))
        let a = UIColor(self).cgColor.components ?? [0, 0, 0, 1]
        let b = UIColor(other).cgColor.components ?? [0, 0, 0, 1]
        let r = (a.count > 0 ? a[0] : 0) * (1 - t) + (b.count > 0 ? b[0] : 0) * t
        let g = (a.count > 1 ? a[1] : 0) * (1 - t) + (b.count > 1 ? b[1] : 0) * t
        let bl = (a.count > 2 ? a[2] : 0) * (1 - t) + (b.count > 2 ? b[2] : 0) * t
        return Color(red: Double(r), green: Double(g), blue: Double(bl))
    }
}
