import SwiftUI

/// Shared PUBG-style 3D-ish scene drawing used by the sensitivity test and
/// the recoil training range. Pure Canvas drawing (no external assets).
enum SceneArt {
    struct Prop {
        let yaw: Double
        let kind: Kind
        let scale: Double
        enum Kind { case tree, bush, rock, crate }
    }

    static let props: [Prop] = [
        Prop(yaw: -74, kind: .tree, scale: 1.15),
        Prop(yaw: -52, kind: .bush, scale: 1.0),
        Prop(yaw: -40, kind: .rock, scale: 0.9),
        Prop(yaw: -28, kind: .tree, scale: 0.72),
        Prop(yaw: -17, kind: .crate, scale: 1.0),
        Prop(yaw: -8, kind: .bush, scale: 0.8),
        Prop(yaw: 8, kind: .tree, scale: 0.82),
        Prop(yaw: 18, kind: .rock, scale: 1.0),
        Prop(yaw: 28, kind: .bush, scale: 1.1),
        Prop(yaw: 38, kind: .crate, scale: 0.95),
        Prop(yaw: 52, kind: .tree, scale: 1.05),
        Prop(yaw: 72, kind: .bush, scale: 1.15),
    ]

    static func horizonY(size: CGSize, cameraPitch: Double, halfPitch: Double) -> CGFloat {
        size.height * 0.42 + CGFloat(cameraPitch / halfPitch) * size.height * 0.14
    }

    static func screenPoint(yaw: Double, pitch: Double, cameraYaw: Double, cameraPitch: Double, size: CGSize, halfYaw: Double, halfPitch: Double) -> CGPoint {
        let hy = horizonY(size: size, cameraPitch: cameraPitch, halfPitch: halfPitch)
        let x = size.width / 2 + CGFloat((yaw - cameraYaw) / halfYaw) * size.width * 0.46
        let y = hy - CGFloat(pitch / halfPitch) * size.height * 0.30
        return CGPoint(x: x, y: y)
    }

    static func drawWorld(in context: inout GraphicsContext, size: CGSize, cameraYaw: Double, cameraPitch: Double, halfYaw: Double, halfPitch: Double, horizonShift: CGFloat = 0) {
        let hy = horizonY(size: size, cameraPitch: cameraPitch, halfPitch: halfPitch) + horizonShift
        // Ground (full screen first so the horizon sits on top cleanly)
        context.fill(
            Path(CGRect(x: 0, y: 0, width: size.width, height: size.height)),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0x101A24), Color(hex: 0x2A3946), Color(hex: 0x6B6A52)]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: max(hy, 1))
            )
        )
        // Sky (overwrite above horizon)
        context.fill(
            Path(CGRect(x: 0, y: 0, width: size.width, height: max(hy, 0))),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0x33485E), Color(hex: 0x6B7F90), Color(hex: 0xC2A98A)]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: max(hy, 1))
            )
        )
        // Sun glow & sun
        let sunX = size.width * (0.70 - CGFloat(cameraYaw / halfYaw) * 0.35)
        let sunY = hy - size.height * 0.13
        let sunCenter = CGPoint(x: sunX, y: sunY)
        context.fill(
            Path(ellipseIn: CGRect(x: sunCenter.x - 130, y: sunCenter.y - 130, width: 260, height: 260)),
            with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE3AE).opacity(0.55), .clear]), center: sunCenter, startRadius: 0, endRadius: 140)
        )
        context.fill(
            Path(ellipseIn: CGRect(x: sunCenter.x - 26, y: sunCenter.y - 26, width: 52, height: 52)),
            with: .color(Color(hex: 0xFFF1D4).opacity(0.9))
        )
        // Clouds
        drawCloud(in: &context, center: CGPoint(x: size.width * 0.2, y: hy * 0.32), scale: 1.0, opacity: 0.35)
        drawCloud(in: &context, center: CGPoint(x: size.width * 0.82, y: hy * 0.24), scale: 0.75, opacity: 0.28)
        drawCloud(in: &context, center: CGPoint(x: size.width * 0.55, y: hy * 0.14), scale: 0.55, opacity: 0.22)

        // Far mountains
        let shift = CGFloat(cameraYaw / halfYaw) * size.width * 0.12
        var far = Path()
        far.move(to: CGPoint(x: 0, y: hy + 2))
        far.addCurve(to: CGPoint(x: size.width * 0.28 - shift * 0.4, y: hy - size.height * 0.10), control1: CGPoint(x: size.width * 0.08 - shift * 0.3, y: hy - size.height * 0.04), control2: CGPoint(x: size.width * 0.2 - shift * 0.4, y: hy - size.height * 0.12))
        far.addCurve(to: CGPoint(x: size.width * 0.55 - shift * 0.3, y: hy - size.height * 0.03), control1: CGPoint(x: size.width * 0.4 - shift * 0.3, y: hy - size.height * 0.09), control2: CGPoint(x: size.width * 0.47 - shift * 0.3, y: hy - size.height * 0.015))
        far.addCurve(to: CGPoint(x: size.width * 0.85 - shift * 0.2, y: hy - size.height * 0.11), control1: CGPoint(x: size.width * 0.7 - shift * 0.2, y: hy - size.height * 0.05), control2: CGPoint(x: size.width * 0.78 - shift * 0.2, y: hy - size.height * 0.12))
        far.addCurve(to: CGPoint(x: size.width + 10, y: hy - size.height * 0.05), control1: CGPoint(x: size.width * 0.93 - shift * 0.1, y: hy - size.height * 0.09), control2: CGPoint(x: size.width * 0.98, y: hy - size.height * 0.06))
        far.addLine(to: CGPoint(x: size.width + 10, y: hy + 4))
        far.closeSubpath()
        context.fill(far, with: .color(Color(hex: 0x53677A).opacity(0.85)))

        var near = Path()
        near.move(to: CGPoint(x: 0, y: hy + 2))
        near.addCurve(to: CGPoint(x: size.width * 0.3 - shift * 0.5, y: hy - size.height * 0.045), control1: CGPoint(x: size.width * 0.1 - shift * 0.4, y: hy - size.height * 0.015), control2: CGPoint(x: size.width * 0.22 - shift * 0.5, y: hy - size.height * 0.06))
        near.addCurve(to: CGPoint(x: size.width * 0.62 - shift * 0.4, y: hy - size.height * 0.015), control1: CGPoint(x: size.width * 0.45 - shift * 0.4, y: hy - size.height * 0.05), control2: CGPoint(x: size.width * 0.55 - shift * 0.4, y: hy - size.height * 0.01))
        near.addCurve(to: CGPoint(x: size.width + 10, y: hy - size.height * 0.04), control1: CGPoint(x: size.width * 0.8 - shift * 0.2, y: hy - size.height * 0.03), control2: CGPoint(x: size.width * 0.92 - shift * 0.2, y: hy - size.height * 0.05))
        near.addLine(to: CGPoint(x: size.width + 10, y: hy + 4))
        near.closeSubpath()
        context.fill(near, with: .color(Color(hex: 0x3E5142).opacity(0.95)))

        // Ground layer (below horizon)
        context.fill(
            Path(CGRect(x: 0, y: hy, width: size.width, height: size.height - hy)),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0x6C6D4B).opacity(0.96), Color(hex: 0x4B5132), Color(hex: 0x2A2D1E)]),
                startPoint: CGPoint(x: 0, y: hy),
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
        // Dirt road diagonally in the distance
        var road = Path()
        road.move(to: CGPoint(x: size.width * 0.30, y: hy))
        road.addLine(to: CGPoint(x: size.width * 0.44, y: hy))
        road.addLine(to: CGPoint(x: size.width * 0.76, y: size.height))
        road.addLine(to: CGPoint(x: size.width * 0.30, y: size.height))
        road.closeSubpath()
        context.fill(road, with: .color(Color(hex: 0x8A7B5C).opacity(0.28)))

        // Ground tufts and lane lines
        var tufts = Path()
        for i in 0..<44 {
            let seedX = Double((i * 37) % 100) / 100.0
            let depth = Double((i * 53) % 100) / 100.0
            let x = size.width * (CGFloat(seedX) * 1.2 - 0.1) - shift * CGFloat(0.4 + depth)
            let t = CGFloat(depth) * CGFloat(depth)
            let y = hy + (size.height - hy) * t * 0.98
            let len = 3 + t * 10
            tufts.move(to: CGPoint(x: x, y: y))
            tufts.addLine(to: CGPoint(x: x - 2 - t * 2, y: y - len))
            tufts.move(to: CGPoint(x: x, y: y))
            tufts.addLine(to: CGPoint(x: x + 3 + t * 2, y: y - len * 0.9))
        }
        context.stroke(tufts, with: .color(Color(hex: 0x3A4326).opacity(0.75)), lineWidth: 1.2)

        // World props sorted far → near
        let scaleH = size.height / 390.0
        for prop in props {
            let point = screenPoint(yaw: prop.yaw, pitch: 0, cameraYaw: cameraYaw, cameraPitch: cameraPitch, size: size, halfYaw: halfYaw, halfPitch: halfPitch)
            if point.x < -140 || point.x > size.width + 140 { continue }
            let base = CGPoint(x: point.x, y: hy + size.height * 0.13 + CGFloat(prop.scale) * 14 * scaleH)
            let s = CGFloat(prop.scale) * scaleH
            switch prop.kind {
            case .tree:
                drawTree(in: &context, base: base, scale: s)
            case .bush:
                drawBush(in: &context, base: base, scale: s)
            case .rock:
                drawRock(in: &context, base: base, scale: s)
            case .crate:
                drawCrate(in: &context, base: base, scale: s)
            }
        }

        // Bottom vignette
        context.fill(
            Path(CGRect(x: 0, y: size.height * 0.55, width: size.width, height: size.height * 0.45)),
            with: .linearGradient(Gradient(colors: [.clear, Color.black.opacity(0.38)]), startPoint: CGPoint(x: 0, y: size.height * 0.55), endPoint: CGPoint(x: 0, y: size.height))
        )
    }

    private static func drawCloud(in context: inout GraphicsContext, center: CGPoint, scale: CGFloat, opacity: Double) {
        let blobs: [(CGFloat, CGFloat, CGFloat)] = [(-40, 6, 26), (-12, -4, 34), (22, 0, 30), (46, 8, 22)]
        for blob in blobs {
            let rect = CGRect(x: center.x + blob.0 * scale - blob.2 * scale, y: center.y + blob.1 * scale - blob.2 * scale * 0.55, width: blob.2 * 2 * scale, height: blob.2 * 1.1 * scale)
            context.fill(Path(ellipseIn: rect), with: .color(Color.white.opacity(opacity)))
        }
    }

    private static func drawTree(in context: inout GraphicsContext, base: CGPoint, scale: CGFloat) {
        let trunkW = 8 * scale
        let trunkH = 46 * scale
        let trunk = Path(roundedRect: CGRect(x: base.x - trunkW / 2, y: base.y - trunkH, width: trunkW, height: trunkH), cornerRadius: 2)
        context.fill(trunk, with: .color(Color(hex: 0x3D2E20)))
        context.fill(Path(ellipseIn: CGRect(x: base.x - 58 * scale, y: base.y - trunkH - 66 * scale, width: 116 * scale, height: 100 * scale)), with: .color(Color(hex: 0x3B5A2A)))
        context.fill(Path(ellipseIn: CGRect(x: base.x - 74 * scale, y: base.y - trunkH - 46 * scale, width: 82 * scale, height: 74 * scale)), with: .color(Color(hex: 0x466A30)))
        context.fill(Path(ellipseIn: CGRect(x: base.x - 10 * scale, y: base.y - trunkH - 52 * scale, width: 84 * scale, height: 72 * scale)), with: .color(Color(hex: 0x335023)))
        context.fill(Path(ellipseIn: CGRect(x: base.x - 46 * scale, y: base.y - trunkH - 76 * scale, width: 56 * scale, height: 46 * scale)), with: .color(Color(hex: 0x527838).opacity(0.9)))
        context.fill(Path(ellipseIn: CGRect(x: base.x - 78 * scale, y: base.y - 8 * scale, width: 156 * scale, height: 18 * scale)), with: .color(.black.opacity(0.24)))
    }

    private static func drawBush(in context: inout GraphicsContext, base: CGPoint, scale: CGFloat) {
        for (dx, w, h) in [(-22.0, 52.0, 34.0), (4.0, 56.0, 40.0), (26.0, 40.0, 28.0)] {
            let rect = CGRect(x: base.x + CGFloat(dx) * scale - CGFloat(w) * scale / 2, y: base.y - CGFloat(h) * scale, width: CGFloat(w) * scale, height: CGFloat(h) * scale)
            context.fill(Path(ellipseIn: rect), with: .color(Color(hex: 0x3E5A2E)))
        }
        context.fill(Path(ellipseIn: CGRect(x: base.x - 40 * scale - 4, y: base.y - 5 * scale, width: 88 * scale, height: 12 * scale)), with: .color(.black.opacity(0.22)))
    }

    private static func drawRock(in context: inout GraphicsContext, base: CGPoint, scale: CGFloat) {
        var rock = Path()
        rock.move(to: CGPoint(x: base.x - 30 * scale, y: base.y))
        rock.addLine(to: CGPoint(x: base.x - 20 * scale, y: base.y - 22 * scale))
        rock.addLine(to: CGPoint(x: base.x + 2 * scale, y: base.y - 32 * scale))
        rock.addLine(to: CGPoint(x: base.x + 24 * scale, y: base.y - 20 * scale))
        rock.addLine(to: CGPoint(x: base.x + 32 * scale, y: base.y))
        rock.closeSubpath()
        context.fill(rock, with: .color(Color(hex: 0x77756B)))
        context.stroke(rock, with: .color(.black.opacity(0.25)), lineWidth: 1)
        var facet = Path()
        facet.move(to: CGPoint(x: base.x - 20 * scale, y: base.y - 22 * scale))
        facet.addLine(to: CGPoint(x: base.x + 2 * scale, y: base.y - 32 * scale))
        facet.addLine(to: CGPoint(x: base.x + 6 * scale, y: base.y - 14 * scale))
        facet.addLine(to: CGPoint(x: base.x - 12 * scale, y: base.y - 8 * scale))
        facet.closeSubpath()
        context.fill(facet, with: .color(Color(hex: 0x8E8C80).opacity(0.8)))
    }

    private static func drawCrate(in context: inout GraphicsContext, base: CGPoint, scale: CGFloat) {
        let w: CGFloat = 42 * scale
        let h: CGFloat = 34 * scale
        let rect = CGRect(x: base.x - w / 2, y: base.y - h, width: w, height: h)
        let path = Path(roundedRect: rect, cornerRadius: 2)
        context.fill(path, with: .color(Color(hex: 0x6E5B3E)))
        context.stroke(path, with: .color(Color(hex: 0x3E3222)), lineWidth: 1.5)
        var lines = Path()
        lines.move(to: CGPoint(x: rect.minX + 3, y: rect.midY)); lines.addLine(to: CGPoint(x: rect.maxX - 3, y: rect.midY))
        lines.move(to: CGPoint(x: rect.midX, y: rect.minY + 3)); lines.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - 3))
        context.stroke(lines, with: .color(Color(hex: 0x3E3222).opacity(0.65)), lineWidth: 1.5)
    }

    // MARK: - Enemy soldier (target dummy)

    static func drawEnemy(in context: inout GraphicsContext, at center: CGPoint, height: CGFloat, hitRatio: CGFloat, alpha: Double = 1) {
        let h = height
        let cx = center.x
        let topY = center.y - h * 0.55
        let bottomY = topY + h
        // Shadow
        let shadow = Path(ellipseIn: CGRect(x: cx - h * 0.30, y: bottomY - h * 0.045, width: h * 0.60, height: h * 0.10))
        context.fill(shadow, with: .color(.black.opacity(0.35 * alpha)))

        let olive = Color(hex: 0x4D5A3A).opacity(alpha)
        let oliveDark = Color(hex: 0x36412A).opacity(alpha)
        let vest = Color(hex: 0x2A3022).opacity(alpha)
        let pants = Color(hex: 0x4A5339).opacity(alpha)
        let skin = Color(hex: 0xB98D6D).opacity(alpha)
        let boots = Color(hex: 0x1C1C19).opacity(alpha)
        let outline = Color.black.opacity(0.4 * alpha)

        // Legs
        let legW = h * 0.105
        let legTop = topY + h * 0.56
        let legBottom = bottomY - h * 0.07
        for offset in [-h * 0.14, h * 0.03] {
            let rect = CGRect(x: cx + offset, y: legTop, width: legW, height: legBottom - legTop)
            let path = Path(roundedRect: rect, cornerRadius: legW * 0.35)
            context.fill(path, with: .color(pants))
            context.stroke(path, with: .color(outline), lineWidth: max(1, h * 0.008))
        }
        // Knee pads
        for offset in [-h * 0.14 + legW / 2, h * 0.03 + legW / 2] {
            let knee = Path(ellipseIn: CGRect(x: cx + offset - legW * 0.3, y: topY + h * 0.74, width: legW * 0.6, height: legW * 0.5))
            context.fill(knee, with: .color(oliveDark))
        }
        // Boots
        for offset in [-h * 0.15, h * 0.02] {
            let boot = Path(roundedRect: CGRect(x: cx + offset, y: legBottom - h * 0.03, width: legW * 1.15, height: h * 0.09), cornerRadius: h * 0.022)
            context.fill(boot, with: .color(boots))
        }
        // Arms
        let armW = h * 0.085
        let shoulderY = topY + h * 0.24
        for rect in [
            CGRect(x: cx - h * 0.30, y: shoulderY, width: armW, height: h * 0.34),
            CGRect(x: cx + h * 0.30 - armW, y: shoulderY, width: armW, height: h * 0.34),
        ] {
            let path = Path(roundedRect: rect, cornerRadius: armW * 0.5)
            context.fill(path, with: .color(olive))
            context.stroke(path, with: .color(outline), lineWidth: max(1, h * 0.008))
        }
        // Gloves
        for x in [cx - h * 0.30 + armW / 2, cx + h * 0.30 - armW / 2] {
            let glove = Path(ellipseIn: CGRect(x: x - armW * 0.45, y: shoulderY + h * 0.32, width: armW * 0.9, height: armW * 0.9))
            context.fill(glove, with: .color(Color(hex: 0x23251F).opacity(alpha)))
        }
        // Torso
        let torsoRect = CGRect(x: cx - h * 0.22, y: topY + h * 0.22, width: h * 0.44, height: h * 0.38)
        let torso = Path(roundedRect: torsoRect, cornerRadius: h * 0.09)
        context.fill(torso, with: .color(olive))
        context.stroke(torso, with: .color(outline), lineWidth: max(1, h * 0.008))
        // Tactical vest
        let vestRect = torsoRect.insetBy(dx: h * 0.03, dy: h * 0.02)
        let vestPath = Path(roundedRect: vestRect, cornerRadius: h * 0.06)
        context.fill(vestPath, with: .color(vest))
        for offset in [-h * 0.11, h * 0.03] {
            let pouch = Path(roundedRect: CGRect(x: cx + offset, y: topY + h * 0.40, width: h * 0.085, height: h * 0.11), cornerRadius: h * 0.018)
            context.fill(pouch, with: .color(Color(hex: 0x1D2217).opacity(alpha)))
        }
        // Neck & head
        let headR = h * 0.085
        let headCenter = CGPoint(x: cx, y: topY + h * 0.125)
        let neck = Path(roundedRect: CGRect(x: cx - headR * 0.38, y: headCenter.y + headR * 0.6, width: headR * 0.76, height: headR * 0.8), cornerRadius: headR * 0.2)
        context.fill(neck, with: .color(skin))
        let head = Path(ellipseIn: CGRect(x: headCenter.x - headR, y: headCenter.y - headR * 1.1, width: headR * 2, height: headR * 2.3))
        context.fill(head, with: .color(skin))
        context.stroke(head, with: .color(outline), lineWidth: max(1, h * 0.008))
        // Helmet (level 2/3)
        let helmet = Path(ellipseIn: CGRect(x: headCenter.x - headR * 1.18, y: headCenter.y - headR * 1.45, width: headR * 2.36, height: headR * 1.75))
        context.fill(helmet, with: .color(oliveDark))
        context.stroke(helmet, with: .color(outline), lineWidth: max(1, h * 0.008))
        let visor = Path(roundedRect: CGRect(x: headCenter.x - headR * 0.78, y: headCenter.y - headR * 0.42, width: headR * 1.56, height: headR * 0.42), cornerRadius: headR * 0.14)
        context.fill(visor, with: .color(Color(hex: 0x171C14).opacity(alpha)))
        // Rifle across chest
        var rifle = Path()
        rifle.move(to: CGPoint(x: cx - h * 0.30, y: topY + h * 0.42))
        rifle.addLine(to: CGPoint(x: cx + h * 0.27, y: topY + h * 0.30))
        context.stroke(rifle, with: .color(Color(hex: 0x161714).opacity(alpha)), style: StrokeStyle(lineWidth: h * 0.045, lineCap: .round))
        // Chest hit indicator dot
        let dotR = h * 0.02
        let chest = CGPoint(x: cx, y: center.y)
        context.fill(Path(ellipseIn: CGRect(x: chest.x - dotR, y: chest.y - dotR, width: dotR * 2, height: dotR * 2)), with: .color(Palette.red.opacity(0.85 * alpha)))

        // Aim-ring overlay around the target's hit zone
        if hitRatio > 0 {
            let rx = h * hitRatio * 0.5
            let ry = h * hitRatio * 0.62
            let ringRect = CGRect(x: cx - rx, y: center.y - ry, width: rx * 2, height: ry * 2)
            let ring = Path(ellipseIn: ringRect)
            context.stroke(ring, with: .color(Palette.red.opacity(0.9)), style: StrokeStyle(lineWidth: max(2, h * 0.012), dash: [h * 0.045, h * 0.03]))
            let inner = Path(ellipseIn: CGRect(x: cx - rx * 0.14, y: center.y - ry * 0.14, width: rx * 0.28, height: ry * 0.28))
            context.fill(inner, with: .color(Palette.red.opacity(0.9)))
        }
    }

    // MARK: - Player character (TPP, seen from behind) and FPP gun

    static func drawPlayer(in context: inout GraphicsContext, size: CGSize, mode: String, recoilKick: CGFloat = 0, bob: CGFloat = 0) {
        if mode == "fpp" {
            drawFPVGun(in: &context, size: size, recoilKick: recoilKick)
            return
        }
        let h = size.height * 0.74
        let cx = size.width / 2 - size.width * 0.02
        let baseY = size.height + h * 0.16 + bob
        let topY = baseY - h

        let jacket = Color(hex: 0x3E4A30)
        let jacketDark = Color(hex: 0x2E3824)
        let pack = Color(hex: 0x4A3B28)
        let packDark = Color(hex: 0x33281B)
        let helmet = Color(hex: 0x2B3322)
        let glove = Color(hex: 0x22241E)

        // Soft shadow glow under player
        context.fill(
            Path(ellipseIn: CGRect(x: cx - h * 0.45, y: baseY - h * 0.25, width: h * 0.9, height: h * 0.3)),
            with: .color(.black.opacity(0.35))
        )
        // Shoulders / back
        let backRect = CGRect(x: cx - h * 0.26, y: topY + h * 0.30, width: h * 0.52, height: h * 0.52)
        let back = Path(roundedRect: backRect, cornerRadius: h * 0.12)
        context.fill(back, with: .color(jacket))
        let seam = Path { p in
            p.move(to: CGPoint(x: cx, y: topY + h * 0.34))
            p.addLine(to: CGPoint(x: cx, y: baseY))
        }
        context.stroke(seam, with: .color(Color.black.opacity(0.3)), lineWidth: h * 0.012)
        // Arms going forward to hold the gun (foreshortened)
        let leftArm = CGRect(x: cx - h * 0.34, y: topY + h * 0.36, width: h * 0.14, height: h * 0.38)
        let rightArm = CGRect(x: cx + h * 0.20, y: topY + h * 0.36, width: h * 0.14, height: h * 0.38)
        for arm in [leftArm, rightArm] {
            let path = Path(roundedRect: arm, cornerRadius: h * 0.07)
            context.fill(path, with: .color(jacketDark))
        }
        // Hands
        context.fill(Path(ellipseIn: CGRect(x: cx - h * 0.30, y: topY + h * 0.66, width: h * 0.12, height: h * 0.12)), with: .color(glove))
        context.fill(Path(ellipseIn: CGRect(x: cx + h * 0.14, y: topY + h * 0.56, width: h * 0.12, height: h * 0.12)), with: .color(glove))
        // Backpack (level 2/3)
        let packRect = CGRect(x: cx - h * 0.20 - recoilKick * 0.3, y: topY + h * 0.38, width: h * 0.40, height: h * 0.34)
        let packPath = Path(roundedRect: packRect, cornerRadius: h * 0.07)
        context.fill(packPath, with: .color(pack))
        context.stroke(packPath, with: .color(Color.black.opacity(0.4)), lineWidth: h * 0.01)
        let pocket = Path(roundedRect: CGRect(x: packRect.minX + h * 0.05, y: packRect.minY + h * 0.16, width: packRect.width - h * 0.1, height: h * 0.12), cornerRadius: h * 0.035)
        context.fill(pocket, with: .color(packDark))
        // Straps
        for x in [cx - h * 0.16, cx + h * 0.12] {
            let strap = Path(roundedRect: CGRect(x: x, y: topY + h * 0.30, width: h * 0.04, height: h * 0.16), cornerRadius: h * 0.02)
            context.fill(strap, with: .color(Color(hex: 0x1F2418)))
        }
        // Neck & helmet from behind
        let headR = h * 0.095
        let headCenter = CGPoint(x: cx, y: topY + h * 0.17)
        context.fill(Path(roundedRect: CGRect(x: cx - headR * 0.4, y: headCenter.y + headR * 0.6, width: headR * 0.8, height: headR * 0.8), cornerRadius: headR * 0.2), with: .color(Color(hex: 0xA07A5E)))
        let helm = Path(ellipseIn: CGRect(x: headCenter.x - headR * 1.22, y: headCenter.y - headR * 1.25, width: headR * 2.44, height: headR * 2.55))
        context.fill(helm, with: .color(helmet))
        context.stroke(helm, with: .color(.black.opacity(0.45)), lineWidth: h * 0.01)
        let helmRim = Path(ellipseIn: CGRect(x: headCenter.x - headR * 1.26, y: headCenter.y + headR * 0.25, width: headR * 2.52, height: headR * 0.5))
        context.fill(helmRim, with: .color(Color(hex: 0x232A1C)))
        let helmShine = Path(ellipseIn: CGRect(x: headCenter.x - headR * 0.55, y: headCenter.y - headR * 0.95, width: headR * 0.9, height: headR * 0.45))
        context.fill(helmShine, with: .color(Color.white.opacity(0.08)))

        // Rifle sticking out on the right side, pointing forward/up
        var gun = Path()
        gun.move(to: CGPoint(x: cx + h * 0.17, y: topY + h * 0.62))
        gun.addLine(to: CGPoint(x: cx + h * 0.34, y: topY + h * 0.30))
        gun.addLine(to: CGPoint(x: cx + h * 0.32, y: topY + h * 0.235))
        gun.addLine(to: CGPoint(x: cx + h * 0.30, y: topY + h * 0.26))
        gun.addLine(to: CGPoint(x: cx + h * 0.28, y: topY + h * 0.30))
        gun.addLine(to: CGPoint(x: cx + h * 0.12, y: topY + h * 0.58))
        gun.closeSubpath()
        context.fill(gun, with: .color(Color(hex: 0x1B1C19)))
        let barrel = Path { p in
            p.move(to: CGPoint(x: cx + h * 0.32, y: topY + h * 0.29))
            p.addLine(to: CGPoint(x: cx + h * 0.42, y: topY + h * 0.20))
        }
        context.stroke(barrel, with: .color(Color(hex: 0x141514)), style: StrokeStyle(lineWidth: h * 0.026, lineCap: .round))
        let mag = Path(roundedRect: CGRect(x: cx + h * 0.20, y: topY + h * 0.45, width: h * 0.06, height: h * 0.14), cornerRadius: h * 0.02)
        context.fill(mag, with: .color(Color(hex: 0x25221D)))
    }

    private static func drawFPVGun(in context: inout GraphicsContext, size: CGSize, recoilKick: CGFloat) {
        let h = size.height
        let baseY = size.height + h * 0.05 + recoilKick
        let cx = size.width * 0.64
        // Gun body
        var body = Path()
        body.move(to: CGPoint(x: cx - h * 0.24, y: baseY))
        body.addLine(to: CGPoint(x: cx - h * 0.20, y: baseY - h * 0.30))
        body.addLine(to: CGPoint(x: cx + h * 0.06, y: baseY - h * 0.33))
        body.addLine(to: CGPoint(x: cx + h * 0.12, y: baseY - h * 0.30))
        body.addLine(to: CGPoint(x: cx + h * 0.14, y: baseY - h * 0.24))
        body.addLine(to: CGPoint(x: cx + h * 0.10, y: baseY - h * 0.20))
        body.addLine(to: CGPoint(x: cx + h * 0.12, y: baseY - h * 0.05))
        body.addLine(to: CGPoint(x: cx + h * 0.02, y: baseY))
        body.closeSubpath()
        context.fill(body, with: .color(Color(hex: 0x1B1C19)))
        // Barrel
        let barrel = Path { p in
            p.move(to: CGPoint(x: cx - h * 0.10, y: baseY - h * 0.30))
            p.addLine(to: CGPoint(x: cx - h * 0.02, y: baseY - h * 0.52))
        }
        context.stroke(barrel, with: .color(Color(hex: 0x121312)), style: StrokeStyle(lineWidth: h * 0.052, lineCap: .round))
        // Handguard highlights
        let rail = Path { p in
            p.move(to: CGPoint(x: cx - h * 0.18, y: baseY - h * 0.29))
            p.addLine(to: CGPoint(x: cx + h * 0.04, y: baseY - h * 0.31))
        }
        context.stroke(rail, with: .color(Color(hex: 0x2F302B)), style: StrokeStyle(lineWidth: h * 0.02, lineCap: .round))
        // Hands / gloves
        context.fill(Path(ellipseIn: CGRect(x: cx - h * 0.24, y: baseY - h * 0.16, width: h * 0.20, height: h * 0.16)), with: .color(Color(hex: 0x23251F)))
        context.fill(Path(ellipseIn: CGRect(x: cx - h * 0.06, y: baseY - h * 0.26, width: h * 0.18, height: h * 0.15)), with: .color(Color(hex: 0x23251F)))
        // Muzzle flash
        let flashCenter = CGPoint(x: cx - h * 0.02, y: baseY - h * 0.54)
        context.fill(
            Path(ellipseIn: CGRect(x: flashCenter.x - 22, y: flashCenter.y - 22, width: 44, height: 44)),
            with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE08A).opacity(0.75), .clear]), center: flashCenter, startRadius: 0, endRadius: 24)
        )
    }

    // MARK: - Crosshair / HUD

    static func drawCrosshair(in context: inout GraphicsContext, at point: CGPoint, scale: CGFloat, color: Color = Palette.bone) {
        let gap = 7 * scale
        let length = 15 * scale
        var lines = Path()
        lines.move(to: CGPoint(x: point.x - gap - length, y: point.y)); lines.addLine(to: CGPoint(x: point.x - gap, y: point.y))
        lines.move(to: CGPoint(x: point.x + gap, y: point.y)); lines.addLine(to: CGPoint(x: point.x + gap + length, y: point.y))
        lines.move(to: CGPoint(x: point.x, y: point.y - gap - length)); lines.addLine(to: CGPoint(x: point.x, y: point.y - gap))
        lines.move(to: CGPoint(x: point.x, y: point.y + gap)); lines.addLine(to: CGPoint(x: point.x, y: point.y + gap + length))
        context.stroke(lines, with: .color(color), style: StrokeStyle(lineWidth: 2.6 * scale, lineCap: .round))
        let dotR = 2.2 * scale
        context.fill(Path(ellipseIn: CGRect(x: point.x - dotR, y: point.y - dotR, width: dotR * 2, height: dotR * 2)), with: .color(Palette.red))
        let ringR = 13 * scale
        context.stroke(Path(ellipseIn: CGRect(x: point.x - ringR, y: point.y - ringR, width: ringR * 2, height: ringR * 2)), with: .color(color.opacity(0.25)), lineWidth: 1.4 * scale)
    }

    static func drawMuzzleFlash(in context: inout GraphicsContext, at point: CGPoint, scale: CGFloat, seed: Double) {
        for i in 0..<6 {
            let angle = Double(i) * 60.0 + seed * 40.0
            let length = (16.0 + Double(i % 3) * 8.0) * Double(scale)
            let rad = angle * .pi / 180.0
            let end = CGPoint(x: point.x + CGFloat(cos(rad)) * CGFloat(length), y: point.y + CGFloat(sin(rad)) * CGFloat(length))
            var spike = Path()
            spike.move(to: CGPoint(x: point.x + CGFloat(cos(rad + 0.5)) * 5 * scale, y: point.y + CGFloat(sin(rad + 0.5)) * 5 * scale))
            spike.addLine(to: end)
            spike.addLine(to: CGPoint(x: point.x + CGFloat(cos(rad - 0.5)) * 5 * scale, y: point.y + CGFloat(sin(rad - 0.5)) * 5 * scale))
            spike.closeSubpath()
            context.fill(spike, with: .color(Color(hex: 0xFFD37A).opacity(0.85)))
        }
        context.fill(Path(ellipseIn: CGRect(x: point.x - 9 * scale, y: point.y - 9 * scale, width: 18 * scale, height: 18 * scale)), with: .color(Color(hex: 0xFFF1C9).opacity(0.9)))
    }

    // MARK: - Recoil pattern chart

    static func drawPattern(in context: inout GraphicsContext, size: CGSize, points: [CGPoint]) {
        guard !points.isEmpty else { return }
        let padX: CGFloat = 42
        let padY: CGFloat = 22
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
