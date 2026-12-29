import SwiftUI

private func _fp(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

private func _flimb(_ ctx: inout GraphicsContext, _ points: [CGPoint], width: CGFloat, color: Color, outline: Color, outlineWidth: CGFloat) {
    guard let first = points.first, points.count >= 2 else { return }
    var path = Path()
    path.move(to: first)
    for p in points.dropFirst() { path.addLine(to: p) }
    if outlineWidth > 0 {
        ctx.stroke(path, with: .color(outline), style: StrokeStyle(lineWidth: width + outlineWidth * 2, lineCap: .round, lineJoin: .round))
    }
    ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
}

extension SceneArt {
    // MARK: - FPP weapon view

    static func drawFPVGun(in ctx: inout GraphicsContext, size: CGSize, anim a: PlayerAnimation) {
        let s = size.height / 100.0
        let t = a.time
        // Like the reference site, the first-person weapon stays steady while
        // aiming: no idle bob, breathing or look-sway. It only kicks upward on
        // firing (the `rec` impulse).
        let look: CGFloat = 0
        let pitch: CGFloat = 0
        let strafe: CGFloat = 0
        let rec = CGFloat(max(0, min(1, a.recoil)))
        let firing = a.firing || rec > 0.14
        let bob: CGFloat = 0
        let breath: CGFloat = 0

        let cx = size.width * 0.70 + (-look * 2.4 + strafe * 1.6) * s
        let baseY = size.height * 1.035 + (pitch * 1.8 + bob + rec * 2.2 + breath) * s

        let outline = Color.black.opacity(0.55)
        let lw: CGFloat = 0.65
        let sleeve = Color(hex: 0x4A5438)
        let sleeveDark = Color(hex: 0x353D2A)
        let glove = Color(hex: 0x23271F)
        let gloveLight = Color(hex: 0x343A2E)
        let skin = Color(hex: 0xBE9475)

        // Gun-space helper (gun layer is rotated by -16 degrees)
        let gunAngle: CGFloat = -16.0
        let rad = gunAngle * .pi / 180.0
        let gcos = cos(rad)
        let gsin = sin(rad)
        let gunTX: CGFloat = -2.0 - rec * 1.2
        let gunTY: CGFloat = 2.5 + rec * 2.6
        func toOuter(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            let rx = x * gcos - y * gsin
            let ry = x * gsin + y * gcos
            return CGPoint(x: gunTX + rx, y: gunTY + ry)
        }

        ctx.drawLayer { layer in
            layer.translateBy(x: cx, y: baseY)
            layer.scaleBy(x: s, y: s)
            layer.rotate(by: .degrees(Double(-look * 1.4 - strafe * 1.2 + rec * 2.6)))

            // ---- Left supporting arm (sleeve + glove wrist), mostly behind the handguard ----
            let wristL = toOuter(-1.0, -24.0)
            let elbowL = _fp(wristL.x - 26, wristL.y + 22)
            let originL = _fp(elbowL.x - 28, elbowL.y + 24)
            _flimb(&layer, [originL, elbowL, wristL], width: 11.0, color: sleeveDark, outline: outline, outlineWidth: lw)
            _flimb(&layer, [elbowL, wristL], width: 10.2, color: sleeve, outline: outline, outlineWidth: lw)
            // Rolled sleeve cuff
            let cuffL = CGPoint(x: wristL.x - 1.6, y: wristL.y + 2.6)
            var cuffPath = Path()
            cuffPath.move(to: CGPoint(x: cuffL.x - 5.6, y: cuffL.y + 1.6))
            cuffPath.addLine(to: CGPoint(x: cuffL.x + 5.4, y: cuffL.y - 1.8))
            layer.stroke(cuffPath, with: .color(Color(hex: 0x606B49)), style: StrokeStyle(lineWidth: 4.0, lineCap: .round))
            layer.stroke(cuffPath, with: .color(outline.opacity(0.7)), style: StrokeStyle(lineWidth: 0.7, lineCap: .round))
            // Wrist skin + glove base
            layer.fill(Path(ellipseIn: CGRect(x: wristL.x - 4.8, y: wristL.y - 4.6, width: 9.6, height: 9.2)), with: .color(skin))
            layer.stroke(Path(ellipseIn: CGRect(x: wristL.x - 4.8, y: wristL.y - 4.6, width: 9.6, height: 9.2)), with: .color(outline), lineWidth: lw)
            layer.fill(Path(ellipseIn: CGRect(x: wristL.x - 5.4, y: wristL.y - 6.2, width: 10.8, height: 10.2)), with: .color(glove))
            layer.stroke(Path(ellipseIn: CGRect(x: wristL.x - 5.4, y: wristL.y - 6.2, width: 10.8, height: 10.2)), with: .color(outline), lineWidth: lw)

            // ---- Right trigger arm (bottom-right) ----
            let wristR = toOuter(4.0, 9.0)
            let originR = _fp(wristR.x + 34, wristR.y + 34)
            let elbowR = _fp(wristR.x + 22, wristR.y + 20)
            _flimb(&layer, [originR, elbowR, wristR], width: 12.0, color: sleeveDark, outline: outline, outlineWidth: lw)
            _flimb(&layer, [elbowR, wristR], width: 11.0, color: sleeve, outline: outline, outlineWidth: lw)
            let cuffR = CGPoint(x: wristR.x + 2.2, y: wristR.y + 3.4)
            var cuffPathR = Path()
            cuffPathR.move(to: CGPoint(x: cuffR.x - 5.8, y: cuffR.y + 1.2))
            cuffPathR.addLine(to: CGPoint(x: cuffR.x + 5.8, y: cuffR.y - 1.2))
            layer.stroke(cuffPathR, with: .color(Color(hex: 0x606B49)), style: StrokeStyle(lineWidth: 4.2, lineCap: .round))
            layer.stroke(cuffPathR, with: .color(outline.opacity(0.7)), style: StrokeStyle(lineWidth: 0.7, lineCap: .round))
            layer.fill(Path(ellipseIn: CGRect(x: wristR.x - 5.6, y: wristR.y - 5.0, width: 11.2, height: 10.4)), with: .color(glove))
            layer.stroke(Path(ellipseIn: CGRect(x: wristR.x - 5.6, y: wristR.y - 5.0, width: 11.2, height: 10.4)), with: .color(outline), lineWidth: lw)

            // ---- Rifle (gun space: barrel points toward -y) ----
            layer.drawLayer { gun in
                gun.translateBy(x: gunTX, y: gunTY)
                gun.rotate(by: .degrees(Double(gunAngle + rec * 2.6)))

                let gunDark = Color(hex: 0x131512)
                let gunBody = Color(hex: 0x222521)
                let gunMid = Color(hex: 0x2E322C)
                let gunLight = Color(hex: 0x454B43)
                let gunEdge = Color(hex: 0x626A5E)

                // Stock (comes toward the camera)
                var stock = Path()
                stock.move(to: _fp(-4.6, 4.0))
                stock.addLine(to: _fp(4.6, 4.0))
                stock.addLine(to: _fp(7.2, 21.0))
                stock.addQuadCurve(to: _fp(5.4, 23.0), control: _fp(7.0, 22.6))
                stock.addLine(to: _fp(-5.6, 23.0))
                stock.addQuadCurve(to: _fp(-7.0, 21.0), control: _fp(-7.0, 22.6))
                stock.closeSubpath()
                gun.fill(stock, with: .linearGradient(Gradient(colors: [gunMid, gunBody, gunDark]), startPoint: _fp(-6, 4), endPoint: _fp(6, 23)))
                gun.stroke(stock, with: .color(outline), lineWidth: lw)
                // Cheek rest
                gun.fill(Path(roundedRect: CGRect(x: -3.6, y: 8.5, width: 7.2, height: 7.5), cornerRadius: 1.6), with: .color(gunDark.opacity(0.8)))
                // Butt pad
                let pad = Path(roundedRect: CGRect(x: -6.2, y: 22.5, width: 12.4, height: 3.0), cornerRadius: 1.2)
                gun.fill(pad, with: .color(Color(hex: 0x0C0D0B)))
                gun.stroke(pad, with: .color(outline.opacity(0.8)), lineWidth: lw * 0.8)
                for i in 0..<4 {
                    gun.fill(Path(CGRect(x: -5.2 + CGFloat(i) * 2.8, y: 23.0, width: 1.2, height: 2.0)), with: .color(Color(hex: 0x262823)))
                }

                // Pistol grip
                var grip = Path()
                grip.move(to: _fp(0.2, 3.0))
                grip.addLine(to: _fp(5.4, 3.0))
                grip.addQuadCurve(to: _fp(7.6, 12.6), control: _fp(6.8, 8.0))
                grip.addLine(to: _fp(4.0, 13.4))
                grip.addQuadCurve(to: _fp(1.2, 6.0), control: _fp(2.2, 9.5))
                grip.closeSubpath()
                gun.fill(grip, with: .linearGradient(Gradient(colors: [gunMid, gunDark]), startPoint: _fp(1, 4), endPoint: _fp(7, 13)))
                gun.stroke(grip, with: .color(outline), lineWidth: lw)

                // Trigger guard
                var guardPath = Path()
                guardPath.move(to: _fp(-1.4, 3.4))
                guardPath.addQuadCurve(to: _fp(0.6, 8.2), control: _fp(-2.4, 6.4))
                guardPath.addQuadCurve(to: _fp(3.6, 7.4), control: _fp(2.0, 9.0))
                gun.stroke(guardPath, with: .color(gunMid), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
                // Trigger
                var trigger = Path()
                trigger.move(to: _fp(0.4, 4.2))
                trigger.addQuadCurve(to: _fp(0.8, 7.0), control: _fp(1.8, 5.6))
                gun.stroke(trigger, with: .color(gunEdge.opacity(0.8)), style: StrokeStyle(lineWidth: 0.7, lineCap: .round))

                // Magazine (curved)
                var mag = Path()
                mag.move(to: _fp(-3.2, 2.4))
                mag.addQuadCurve(to: _fp(-9.0, 13.6), control: _fp(-8.0, 6.0))
                mag.addLine(to: _fp(-3.4, 15.4))
                mag.addQuadCurve(to: _fp(1.0, 2.4), control: _fp(-3.0, 9.0))
                mag.closeSubpath()
                gun.fill(mag, with: .linearGradient(Gradient(colors: [Color(hex: 0x2E322C), Color(hex: 0x181B17)]), startPoint: _fp(0, 3), endPoint: _fp(-8, 15)))
                gun.stroke(mag, with: .color(outline), lineWidth: lw)
                // Magazine ribs
                for i in 0..<3 {
                    var rib = Path()
                    rib.move(to: _fp(-3.6 - CGFloat(i) * 1.5, 5.0 + CGFloat(i) * 3.0))
                    rib.addLine(to: _fp(-0.6 - CGFloat(i) * 1.4, 5.6 + CGFloat(i) * 3.0))
                    gun.stroke(rib, with: .color(gunEdge.opacity(0.28)), style: StrokeStyle(lineWidth: 0.6, lineCap: .round))
                }

                // Receiver
                let receiver = Path(roundedRect: CGRect(x: -5.2, y: -22.0, width: 10.4, height: 26.0), cornerRadius: 1.5)
                gun.fill(receiver, with: .linearGradient(Gradient(colors: [gunLight, gunMid, gunBody, gunDark]), startPoint: _fp(-5, 0), endPoint: _fp(5, 4)))
                gun.stroke(receiver, with: .color(outline), lineWidth: lw)
                // Ejection port
                let port = Path(roundedRect: CGRect(x: 1.2, y: -10.5, width: 3.2, height: 6.6), cornerRadius: 0.9)
                gun.fill(port, with: .color(Color(hex: 0x080908)))
                gun.stroke(port, with: .color(gunEdge.opacity(0.5)), lineWidth: 0.5)
                // Bolt carrier glimpse
                gun.fill(Path(roundedRect: CGRect(x: 1.7, y: -9.8, width: 1.4, height: 4.6), cornerRadius: 0.5), with: .color(gunLight.opacity(0.9)))
                // Charging handle
                let handle = Path(roundedRect: CGRect(x: -1.8, y: 0.6, width: 4.8, height: 2.2), cornerRadius: 0.9)
                gun.fill(handle, with: .color(gunDark))
                gun.stroke(handle, with: .color(gunEdge.opacity(0.55)), lineWidth: 0.5)
                // Receiver highlights
                gun.fill(Path(roundedRect: CGRect(x: -4.8, y: -21.4, width: 1.0, height: 24.6), cornerRadius: 0.5), with: .color(Color.white.opacity(0.10)))
                gun.fill(Path(roundedRect: CGRect(x: 4.0, y: -20.0, width: 0.8, height: 22.0), cornerRadius: 0.4), with: .color(Color.black.opacity(0.35)))
                // Selector / pins
                gun.fill(Path(ellipseIn: CGRect(x: -3.8, y: -1.6, width: 1.5, height: 1.5)), with: .color(gunEdge.opacity(0.6)))
                gun.fill(Path(ellipseIn: CGRect(x: 2.4, y: -1.6, width: 1.5, height: 1.5)), with: .color(gunEdge.opacity(0.6)))
                var selector = Path()
                selector.move(to: _fp(-3.1, -0.9))
                selector.addLine(to: _fp(-1.6, 1.2))
                gun.stroke(selector, with: .color(gunEdge.opacity(0.8)), style: StrokeStyle(lineWidth: 0.8, lineCap: .round))

                // Handguard with rails & vents
                let hg = Path(roundedRect: CGRect(x: -4.6, y: -43.0, width: 9.2, height: 21.5), cornerRadius: 1.9)
                gun.fill(hg, with: .linearGradient(Gradient(colors: [gunMid, gunBody, Color(hex: 0x151814)]), startPoint: _fp(-4, -30), endPoint: _fp(5, -30)))
                gun.stroke(hg, with: .color(outline), lineWidth: lw)
                // Top rail teeth (pictanny rail facing camera)
                for i in 0..<11 {
                    let yy = -42.0 + CGFloat(i) * 1.9
                    gun.fill(Path(roundedRect: CGRect(x: -1.9, y: yy, width: 3.8, height: 1.1), cornerRadius: 0.4), with: .color(gunDark))
                }
                // Side vents
                for i in 0..<4 {
                    let yy = -41.0 + CGFloat(i) * 4.6
                    gun.fill(Path(roundedRect: CGRect(x: -4.1, y: yy, width: 1.5, height: 2.6), cornerRadius: 0.7), with: .color(Color(hex: 0x0B0C0A)))
                    gun.fill(Path(roundedRect: CGRect(x: 2.6, y: yy, width: 1.5, height: 2.6), cornerRadius: 0.7), with: .color(Color(hex: 0x0B0C0A)))
                }
                // Handguard highlight strip
                gun.fill(Path(roundedRect: CGRect(x: -4.3, y: -42.4, width: 0.9, height: 20.4), cornerRadius: 0.4), with: .color(Color.white.opacity(0.09)))

                // Gas block & barrel
                let barrel = Path(roundedRect: CGRect(x: -1.5, y: -63.0, width: 3.0, height: 20.5), cornerRadius: 1.4)
                gun.fill(barrel, with: .linearGradient(Gradient(colors: [gunBody, gunLight, gunDark]), startPoint: _fp(-1.5, 0), endPoint: _fp(1.5, 0)))
                gun.stroke(barrel, with: .color(outline.opacity(0.7)), lineWidth: lw * 0.7)
                let gasBlock = Path(roundedRect: CGRect(x: -2.6, y: -47.2, width: 5.2, height: 4.2), cornerRadius: 1.0)
                gun.fill(gasBlock, with: .color(gunDark))
                gun.stroke(gasBlock, with: .color(gunEdge.opacity(0.45)), lineWidth: 0.5)
                // Front sight
                let fsBase = Path(roundedRect: CGRect(x: -2.0, y: -55.6, width: 4.0, height: 2.6), cornerRadius: 0.7)
                gun.fill(fsBase, with: .color(gunDark))
                let fsPost = Path(roundedRect: CGRect(x: -0.5, y: -58.4, width: 1.0, height: 3.2), cornerRadius: 0.4)
                gun.fill(fsPost, with: .color(gunDark))

                // Muzzle brake
                let brake = Path(roundedRect: CGRect(x: -2.6, y: -66.8, width: 5.2, height: 5.2), cornerRadius: 1.3)
                gun.fill(brake, with: .linearGradient(Gradient(colors: [gunMid, gunDark]), startPoint: _fp(-2.6, 0), endPoint: _fp(2.6, 0)))
                gun.stroke(brake, with: .color(outline), lineWidth: lw)
                for i in 0..<3 {
                    gun.fill(Path(roundedRect: CGRect(x: -2.0, y: -65.9 + CGFloat(i) * 1.4, width: 4.0, height: 0.7), cornerRadius: 0.3), with: .color(Color(hex: 0x070807)))
                }

                // Red dot optic on top of the receiver
                let mount = Path(roundedRect: CGRect(x: -3.4, y: -11.6, width: 6.8, height: 4.2), cornerRadius: 0.9)
                gun.fill(mount, with: .color(gunDark))
                gun.stroke(mount, with: .color(outline.opacity(0.8)), lineWidth: lw * 0.8)
                let housing = Path(roundedRect: CGRect(x: -4.4, y: -24.0, width: 8.8, height: 14.0), cornerRadius: 2.2)
                gun.fill(housing, with: .linearGradient(Gradient(colors: [gunMid, gunDark]), startPoint: _fp(-4, -24), endPoint: _fp(4, -10)))
                gun.stroke(housing, with: .color(outline), lineWidth: lw)
                // Lens
                let lens = Path(roundedRect: CGRect(x: -3.1, y: -22.4, width: 6.2, height: 10.8), cornerRadius: 1.6)
                gun.fill(lens, with: .linearGradient(Gradient(colors: [Color(hex: 0x2A4A4E), Color(hex: 0x16292C), Color(hex: 0x0C1819)]), startPoint: _fp(-3, -22), endPoint: _fp(3, -11)))
                gun.stroke(lens, with: .color(Color(hex: 0x0A0C0B)), lineWidth: 0.7)
                // Lens reflections
                var glare = Path()
                glare.move(to: _fp(-2.4, -20.6))
                glare.addLine(to: _fp(0.2, -22.2))
                gun.stroke(glare, with: .color(Color.white.opacity(0.16)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
                // Red dot
                let dot = _fp(0, -17.0)
                gun.fill(Path(ellipseIn: CGRect(x: dot.x - 2.2, y: dot.y - 2.2, width: 4.4, height: 4.4)), with: .radialGradient(Gradient(colors: [Color(hex: 0xFF4A3D).opacity(0.85), .clear]), center: dot, startRadius: 0, endRadius: 2.2))
                gun.fill(Path(ellipseIn: CGRect(x: dot.x - 0.75, y: dot.y - 0.75, width: 1.5, height: 1.5)), with: .color(Color(hex: 0xFF3B2E)))
                // Optic knobs
                gun.fill(Path(roundedRect: CGRect(x: 4.0, y: -19.5, width: 1.8, height: 3.6), cornerRadius: 0.6), with: .color(gunDark))
                gun.fill(Path(roundedRect: CGRect(x: -1.6, y: -25.4, width: 3.2, height: 1.6), cornerRadius: 0.5), with: .color(gunDark))

                // ---- Left hand fingers wrapped around the handguard ----
                for i in 0..<4 {
                    let fy = -31.6 + CGFloat(i) * 2.5
                    let finger = Path(roundedRect: CGRect(x: -5.8, y: fy, width: 11.2, height: 2.3), cornerRadius: 1.15)
                    gun.fill(finger, with: .color(glove))
                    gun.stroke(finger, with: .color(outline), lineWidth: lw * 0.9)
                    gun.fill(Path(roundedRect: CGRect(x: -4.4, y: fy + 0.35, width: 3.2, height: 0.8), cornerRadius: 0.4), with: .color(gloveLight.opacity(0.75)))
                }
                // Palm / back of glove on the left side
                let palmL = Path(roundedRect: CGRect(x: -8.4, y: -32.4, width: 4.6, height: 11.4), cornerRadius: 2.2)
                gun.fill(palmL, with: .color(glove))
                gun.stroke(palmL, with: .color(outline), lineWidth: lw)
                // Thumb across the top of the handguard
                var thumb = Path()
                thumb.move(to: _fp(-7.0, -29.4))
                thumb.addQuadCurve(to: _fp(-0.8, -35.0), control: _fp(-4.0, -34.4))
                gun.stroke(thumb, with: .color(glove), style: StrokeStyle(lineWidth: 3.0, lineCap: .round))
                gun.stroke(thumb, with: .color(outline.opacity(0.6)), style: StrokeStyle(lineWidth: 0.6, lineCap: .round))

                // ---- Right hand on the grip ----
                let palmR = Path(roundedRect: CGRect(x: 4.6, y: 4.0, width: 5.6, height: 10.8), cornerRadius: 2.6)
                gun.fill(palmR, with: .color(glove))
                gun.stroke(palmR, with: .color(outline), lineWidth: lw)
                for i in 0..<3 {
                    let finger = Path(roundedRect: CGRect(x: 1.2 + CGFloat(i) * 0.5, y: 5.4 + CGFloat(i) * 2.4, width: 7.6, height: 2.3), cornerRadius: 1.15)
                    gun.fill(finger, with: .color(glove))
                    gun.stroke(finger, with: .color(outline), lineWidth: lw * 0.9)
                    gun.fill(Path(roundedRect: CGRect(x: 2.4, y: 5.75 + CGFloat(i) * 2.4, width: 2.6, height: 0.8), cornerRadius: 0.4), with: .color(gloveLight.opacity(0.7)))
                }
                // Trigger finger
                var tf = Path()
                tf.move(to: _fp(1.6, 5.0))
                tf.addQuadCurve(to: _fp(0.4, 5.8), control: _fp(1.0, 5.0))
                gun.stroke(tf, with: .color(glove), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))

                // ---- Muzzle flash, sparks, smoke ----
                let muzzle = _fp(0, -68.6)
                if firing {
                    let flicker = CGFloat(sin(t * 88.0))
                    let flicker2 = CGFloat(sin(t * 53.0 + 1.2))
                    gun.fill(
                        Path(ellipseIn: CGRect(x: muzzle.x - 15, y: muzzle.y - 15, width: 30, height: 30)),
                        with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE2A4).opacity(0.92), Color(hex: 0xFFB347).opacity(0.30), .clear]), center: muzzle, startRadius: 0, endRadius: 15)
                    )
                    SceneArt.muzzleFlashStar(in: &gun, at: muzzle, radius: 13.5 + flicker * 2.8, color: Color(hex: 0xFFCB63))
                    SceneArt.muzzleFlashStar(in: &gun, at: _fp(muzzle.x + flicker2 * 0.8, muzzle.y - 1.0), radius: 7.2 + flicker * 1.2, color: Color(hex: 0xFFF5DA))
                    // Sparks
                    for i in 0..<5 {
                        let ang = -CGFloat.pi / 2 + CGFloat(i - 2) * 0.42 + flicker2 * 0.15
                        let len = (6.0 + CGFloat(i % 2) * 3.5) * (1 + flicker * 0.25)
                        var spark = Path()
                        spark.move(to: CGPoint(x: muzzle.x + cos(ang) * 3, y: muzzle.y + sin(ang) * 3))
                        spark.addLine(to: CGPoint(x: muzzle.x + cos(ang) * len, y: muzzle.y + sin(ang) * len - 2.5))
                        gun.stroke(spark, with: .color(Color(hex: 0xFFE7B0).opacity(0.85)), style: StrokeStyle(lineWidth: 1.0, lineCap: .round))
                    }
                }
                if rec > 0.04 && rec < 0.98 {
                    let age = CGFloat(1 - rec)
                    for i in 0..<4 {
                        let r = 2.6 + age * 5.8 + CGFloat(i) * 1.0
                        let sx = -2.4 - age * 3.0 - CGFloat(i) * 1.6
                        let sy = -70.0 - age * 9.0 - CGFloat(i) * 3.0
                        gun.fill(Path(ellipseIn: CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2)), with: .color(Color(hex: 0xD8D4C8).opacity(Double(0.20 * (1 - age)))))
                    }
                }

                // ---- Ejected shell casing (flies right after a shot) ----
                if rec > 0.04 && rec < 0.99 {
                    let age = CGFloat(1 - rec)
                    let sx = 6.0 + age * 17.0
                    let sy = -6.0 - age * 7.0 + age * age * 22.0
                    gun.drawLayer { sh in
                        sh.translateBy(x: sx, y: sy)
                        sh.rotate(by: .degrees(Double(age * 480)))
                        let casing = Path(roundedRect: CGRect(x: -1.7, y: -0.85, width: 3.4, height: 1.7), cornerRadius: 0.85)
                        sh.fill(casing, with: .color(Color(hex: 0xE6B85C).opacity(Double(1 - age * 0.45))))
                        sh.stroke(casing, with: .color(Color(hex: 0x7A5A22).opacity(0.7)), lineWidth: 0.35)
                    }
                }
            }
        }
    }
}
