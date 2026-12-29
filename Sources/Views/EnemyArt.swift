import SwiftUI

private func _ep(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

private func _elim(_ ctx: inout GraphicsContext, _ points: [CGPoint], width: CGFloat, color: Color, outline: Color, outlineWidth: CGFloat) {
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
    // MARK: - Enemy soldier (animated front view)

    static func drawEnemy(in context: inout GraphicsContext, at feetCenter: CGPoint, height: CGFloat, hitRatio: CGFloat = 0.30, recoil: CGFloat = 0, firing: Bool = false, isDead: Bool = false, hitFlash: CGFloat = 0, time: Double = 0, flinch: CGFloat = 0, deathProgress: CGFloat = 0, hpRatio: CGFloat = -1) {
        guard height > 10 else { return }
        let s = height / 100.0
        let t = time
        let death = isDead ? 1.0 : max(0.0, min(1.0, Double(deathProgress)))
        let fl = max(0.0, min(1.0, Double(flinch)))
        let rec = Double(max(0, min(1, recoil)))
        let flash = max(fl, max(0.0, min(1.0, Double(hitFlash))))

        // The target stands still in an aim stance (no side-stepping, bob or
        // breathing) — only hit flinch, firing kick and the death fall move it.
        let strafe: Double = 0
        let strafeVel: Double = 0
        let moving: Double = 0
        let stepL: Double = 0
        let stepR: Double = 0
        let bob: Double = 0
        let breath: Double = 0

        let outline = Color.black.opacity(0.5)
        let lw: CGFloat = 0.85
        let pants = Color(hex: 0x49523A)
        let pantsDark = Color(hex: 0x343C2A)
        let boots = Color(hex: 0x1A1B17)
        let skin = Color(hex: 0xBD9070)
        let skinShade = Color(hex: 0x8E684E)
        let glove = Color(hex: 0x24281F)
        let gunDark = Color(hex: 0x121411)
        let gunBody = Color(hex: 0x242723)
        let gunLight = Color(hex: 0x3D423B)
        let gunEdge = Color(hex: 0x5A6056)

        context.drawLayer { layer in
            layer.translateBy(x: feetCenter.x, y: feetCenter.y)
            layer.scaleBy(x: s, y: s)

            // Ground shadow
            layer.fill(Path(ellipseIn: CGRect(x: -24, y: -2.8, width: 48, height: 8)), with: .color(.black.opacity(0.36)))

            layer.drawLayer { root in
                if death > 0.001 {
                    root.translateBy(x: CGFloat(death) * 4, y: -CGFloat(death) * 2)
                    root.rotate(by: .degrees(death * 82))
                    root.opacity = 1 - death * 0.45
                }

                root.drawLayer { body in
                    body.translateBy(x: CGFloat(strafe) * 2.2, y: CGFloat(bob))
                    body.rotate(by: .degrees(-Double(strafeVel) * 2.2))

                    // ---- Legs ----
                    let strideL = CGFloat(stepL) * 2.6 * CGFloat(moving)
                    let strideR = CGFloat(stepR) * 2.6 * CGFloat(moving)
                    let liftL = max(0, CGFloat(stepL)) * 3.4 * CGFloat(moving)
                    let liftR = max(0, CGFloat(stepR)) * 3.4 * CGFloat(moving)
                    let hipY: CGFloat = -47.0

                    let lHip = _ep(-6.6, hipY)
                    let lKnee = _ep(-7.5 + strideL * 0.35, -25.5 - liftL * 0.55)
                    let lAnkle = _ep(-7.0 + strideL * 0.95, -5.0 - liftL * 1.2)
                    _elim(&body, [lHip, lKnee], width: 10.4, color: pants, outline: outline, outlineWidth: lw)
                    _elim(&body, [lKnee, lAnkle], width: 8.8, color: pantsDark, outline: outline, outlineWidth: lw)
                    drawKneePad(in: &body, at: lKnee, outline: outline, lw: lw)
                    drawBoot(in: &body, at: lAnkle, outline: outline, lw: lw, color: boots)

                    let rHip = _ep(6.6, hipY)
                    let rKnee = _ep(7.5 + strideR * 0.35, -25.5 - liftR * 0.55)
                    let rAnkle = _ep(7.0 + strideR * 0.95, -5.0 - liftR * 1.2)
                    _elim(&body, [rHip, rKnee], width: 10.4, color: pants, outline: outline, outlineWidth: lw)
                    _elim(&body, [rKnee, rAnkle], width: 8.8, color: pantsDark, outline: outline, outlineWidth: lw)
                    drawKneePad(in: &body, at: rKnee, outline: outline, lw: lw)
                    drawBoot(in: &body, at: rAnkle, outline: outline, lw: lw, color: boots)

                    // ---- Hips, belt, holster ----
                    let hips = Path(roundedRect: CGRect(x: -13.8, y: -54.5, width: 27.6, height: 10.5), cornerRadius: 3.8)
                    body.fill(hips, with: .linearGradient(Gradient(colors: [Color(hex: 0x515B40), Color(hex: 0x343C2A)]), startPoint: _ep(0, -55), endPoint: _ep(0, -44)))
                    body.stroke(hips, with: .color(outline), lineWidth: lw)

                    let belt = Path(roundedRect: CGRect(x: -14.6, y: -55.4, width: 29.2, height: 4.2), cornerRadius: 1.5)
                    body.fill(belt, with: .color(Color(hex: 0x1D2019)))
                    body.stroke(belt, with: .color(outline), lineWidth: lw * 0.7)
                    body.fill(Path(roundedRect: CGRect(x: -2.2, y: -55.8, width: 4.4, height: 4.6), cornerRadius: 1.0), with: .color(Color(hex: 0x6C6A58)))

                    let holster = Path(roundedRect: CGRect(x: 10.5, y: -53.5, width: 5.6, height: 11), cornerRadius: 1.6)
                    body.fill(holster, with: .color(Color(hex: 0x23251E)))
                    body.stroke(holster, with: .color(outline), lineWidth: lw * 0.7)

                    let sidePouch = Path(roundedRect: CGRect(x: -16.5, y: -52, width: 5.2, height: 8.5), cornerRadius: 1.5)
                    body.fill(sidePouch, with: .color(Color(hex: 0x2C3125)))
                    body.stroke(sidePouch, with: .color(outline), lineWidth: lw * 0.7)

                    // ---- Upper body ----
                    body.drawLayer { upper in
                        upper.translateBy(x: CGFloat(fl) * -1.4, y: hipY)
                        upper.rotate(by: .degrees(-Double(strafeVel) * 2.0 - fl * 5.5 + rec * 1.0 + Double(breath) * 0.5))
                        upper.translateBy(x: 0, y: -hipY)
                        upper.translateBy(x: 0, y: CGFloat(breath) * 0.35 + CGFloat(rec) * 0.5 - CGFloat(fl) * 0.9)

                        // Shirt / torso
                        var torso = Path()
                        torso.move(to: _ep(-11.2, -44.5))
                        torso.addQuadCurve(to: _ep(-14.2, -64), control: _ep(-15.4, -53))
                        torso.addQuadCurve(to: _ep(-15.6, -75.5), control: _ep(-16.6, -71))
                        torso.addQuadCurve(to: _ep(-10.2, -80.5), control: _ep(-14.4, -80.6))
                        torso.addQuadCurve(to: _ep(10.2, -80.5), control: _ep(0, -84.2))
                        torso.addQuadCurve(to: _ep(15.6, -75.5), control: _ep(14.4, -80.6))
                        torso.addQuadCurve(to: _ep(14.2, -64), control: _ep(16.6, -71))
                        torso.addQuadCurve(to: _ep(11.2, -44.5), control: _ep(15.4, -53))
                        torso.closeSubpath()
                        upper.fill(torso, with: .linearGradient(Gradient(colors: [Color(hex: 0x566042), Color(hex: 0x414A33), Color(hex: 0x2C3323)]), startPoint: _ep(-8, -82), endPoint: _ep(10, -45)))
                        upper.stroke(torso, with: .color(outline), lineWidth: lw)

                        // Tactical vest
                        let vest = Path(roundedRect: CGRect(x: -12.8, y: -79.2, width: 25.6, height: 28.5), cornerRadius: 3.4)
                        upper.fill(vest, with: .linearGradient(Gradient(colors: [Color(hex: 0x3A4034), Color(hex: 0x262B22), Color(hex: 0x1B1F18)]), startPoint: _ep(-10, -80), endPoint: _ep(10, -50)))
                        upper.stroke(vest, with: .color(outline), lineWidth: lw)

                        let plate = Path(roundedRect: CGRect(x: -9.8, y: -77.4, width: 19.6, height: 14.5), cornerRadius: 2.6)
                        upper.fill(plate, with: .linearGradient(Gradient(colors: [Color(hex: 0x434A3A), Color(hex: 0x2B3026)]), startPoint: _ep(0, -78), endPoint: _ep(0, -62)))
                        upper.stroke(plate, with: .color(Color.white.opacity(0.10)), lineWidth: 0.8)

                        for sx: CGFloat in [-11.6, 7.2] {
                            let strap = Path(roundedRect: CGRect(x: sx, y: -83.5, width: 4.4, height: 9), cornerRadius: 1.4)
                            upper.fill(strap, with: .color(Color(hex: 0x23281E)))
                            upper.stroke(strap, with: .color(outline.opacity(0.7)), lineWidth: lw * 0.6)
                        }

                        let pouchXs: [CGFloat] = [-9.2, -3.1, 3.0]
                        for (i, px) in pouchXs.enumerated() {
                            let pouch = Path(roundedRect: CGRect(x: px, y: -62.5, width: 6.2, height: 10.2), cornerRadius: 1.4)
                            upper.fill(pouch, with: .color(Color(hex: 0x20241C)))
                            upper.stroke(pouch, with: .color(outline.opacity(0.8)), lineWidth: lw * 0.7)
                            let flap = Path(roundedRect: CGRect(x: px - 0.2, y: -62.8, width: 6.6, height: 3.6), cornerRadius: 1.2)
                            upper.fill(flap, with: .color(Color(hex: 0x2E3428)))
                            upper.fill(Path(roundedRect: CGRect(x: px + 2.2, y: -59.8, width: 1.8, height: 2.0), cornerRadius: 0.5), with: .color(Color(hex: 0x89856C).opacity(i == 1 ? 0.9 : 0.5)))
                        }

                        let radio = Path(roundedRect: CGRect(x: -14.6, y: -74.5, width: 4.2, height: 8.2), cornerRadius: 1.2)
                        upper.fill(radio, with: .color(Color(hex: 0x1E211A)))
                        upper.stroke(radio, with: .color(outline.opacity(0.7)), lineWidth: lw * 0.6)
                        var antenna = Path()
                        antenna.move(to: _ep(-13.4, -74.5))
                        antenna.addLine(to: _ep(-14.8, -88.5))
                        upper.stroke(antenna, with: .color(Color(hex: 0x161813)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))

                        for yy: CGFloat in [-54.5, -51.5] {
                            upper.fill(Path(roundedRect: CGRect(x: -13.0, y: yy, width: 26.0, height: 1.2), cornerRadius: 0.5), with: .color(Color(hex: 0x151812).opacity(0.7)))
                        }

                        // ---- Arms ----
                        let shoulderY: CGFloat = -77.5 + CGFloat(breath) * 0.2
                        let rShoulder = _ep(14.6, shoulderY)
                        let rElbow = _ep(19.8 - CGFloat(fl) * 0.8, -63.5 - CGFloat(rec) * 0.8 + CGFloat(fl) * 1.0)
                        let rHand = _ep(10.8 + CGFloat(rec) * 0.4, -66.4 - CGFloat(rec) * 0.8)
                        _elim(&upper, [rShoulder, rElbow], width: 7.4, color: Color(hex: 0x47503A), outline: outline, outlineWidth: lw)
                        _elim(&upper, [rElbow, rHand], width: 6.2, color: Color(hex: 0x3B4430), outline: outline, outlineWidth: lw)

                        let lShoulder = _ep(-14.6, shoulderY)
                        let lElbow = _ep(-19.8 + CGFloat(fl) * 0.8, -63.5 + CGFloat(fl) * 1.0)
                        let lHand = _ep(4.6 + CGFloat(rec) * 0.4, -65.8 - CGFloat(rec) * 0.8)
                        _elim(&upper, [lShoulder, lElbow], width: 7.4, color: Color(hex: 0x47503A), outline: outline, outlineWidth: lw)
                        _elim(&upper, [lElbow, lHand], width: 6.2, color: Color(hex: 0x3B4430), outline: outline, outlineWidth: lw)

                        for sh in [rShoulder, lShoulder] {
                            let pad = Path(ellipseIn: CGRect(x: sh.x - 4.6, y: sh.y - 4.6, width: 9.2, height: 9.2))
                            upper.fill(pad, with: .color(Color(hex: 0x39422F)))
                            upper.stroke(pad, with: .color(outline), lineWidth: lw * 0.8)
                        }

                        // ---- Neck & head ----
                        let headRot = strafe * 3.0 + fl * -8.0
                        let aimJolt = CGFloat(rec) * 1.2
                        upper.drawLayer { head in
                            let neck = Path(roundedRect: CGRect(x: -3.8, y: -89.2, width: 7.6, height: 9.0), cornerRadius: 2.4)
                            head.fill(neck, with: .linearGradient(Gradient(colors: [Color(hex: 0x8E684E), Color(hex: 0xBD9070)]), startPoint: _ep(0, -89), endPoint: _ep(0, -80)))
                            head.stroke(neck, with: .color(outline), lineWidth: lw * 0.8)

                            head.translateBy(x: CGFloat(strafe) * 0.8, y: -aimJolt * 0.4)
                            head.translateBy(x: 0, y: -86)
                            head.scaleBy(x: 0.88, y: 0.88)
                            head.rotate(by: .degrees(headRot))
                            head.translateBy(x: 0, y: 86)

                            // Face
                            var face = Path()
                            face.move(to: _ep(-6.3, -97.2))
                            face.addCurve(to: _ep(-6.1, -88.5), control1: _ep(-6.7, -94.5), control2: _ep(-6.5, -90.5))
                            face.addQuadCurve(to: _ep(0, -86.3), control: _ep(-3.6, -86.0))
                            face.addQuadCurve(to: _ep(6.1, -88.5), control: _ep(3.6, -86.0))
                            face.addCurve(to: _ep(6.3, -97.2), control1: _ep(6.5, -90.5), control2: _ep(6.7, -94.5))
                            face.closeSubpath()
                            head.fill(face, with: .linearGradient(Gradient(colors: [Color(hex: 0xD0A17E), Color(hex: 0xB58564), Color(hex: 0x94694E)]), startPoint: _ep(-5, -99), endPoint: _ep(6, -87)))
                            head.stroke(face, with: .color(outline), lineWidth: lw * 0.85)

                            for ex: CGFloat in [-7.1, 5.9] {
                                head.fill(Path(ellipseIn: CGRect(x: ex, y: -94.2, width: 1.9, height: 3.2)), with: .color(skinShade))
                            }
                            var paint = Path()
                            paint.move(to: _ep(-5.4, -91.6))
                            paint.addLine(to: _ep(-2.8, -92.6))
                            paint.move(to: _ep(2.6, -91.2))
                            paint.addLine(to: _ep(5.2, -92.2))
                            head.stroke(paint, with: .color(Color(hex: 0x3D4A32).opacity(0.75)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))

                            for ex: CGFloat in [-2.9, 1.5] {
                                head.fill(Path(ellipseIn: CGRect(x: ex, y: -95.0, width: 3.0, height: 1.8)), with: .color(Color(hex: 0x171A15)))
                                head.fill(Path(ellipseIn: CGRect(x: ex + 0.8, y: -94.9, width: 0.7, height: 0.7)), with: .color(.white.opacity(0.6)))
                                var brow = Path()
                                brow.move(to: _ep(ex - 0.4, -96.3))
                                brow.addLine(to: _ep(ex + 3.3, -96.0))
                                head.stroke(brow, with: .color(Color(hex: 0x241C15)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
                            }
                            var nose = Path()
                            nose.move(to: _ep(-0.2, -93.6))
                            nose.addLine(to: _ep(-0.9, -90.6))
                            nose.addLine(to: _ep(0.9, -90.5))
                            head.stroke(nose, with: .color(skinShade.opacity(0.8)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round, lineJoin: .round))
                            var mouth = Path()
                            mouth.move(to: _ep(-1.7, -88.6))
                            mouth.addQuadCurve(to: _ep(1.9, -88.7), control: _ep(0.1, -87.9))
                            head.stroke(mouth, with: .color(Color(hex: 0x4A3227).opacity(0.85)), style: StrokeStyle(lineWidth: 0.8, lineCap: .round))

                            // Helmet
                            var dome = Path()
                            dome.move(to: _ep(-8.4, -95.4))
                            dome.addCurve(to: _ep(-7.6, -100.6), control1: _ep(-9.0, -97.0), control2: _ep(-8.9, -99.0))
                            dome.addCurve(to: _ep(0, -103.5), control1: _ep(-6.9, -102.6), control2: _ep(-3.7, -103.5))
                            dome.addCurve(to: _ep(7.6, -100.6), control1: _ep(3.7, -103.5), control2: _ep(6.9, -102.6))
                            dome.addCurve(to: _ep(8.4, -95.4), control1: _ep(8.9, -99.0), control2: _ep(9.0, -97.0))
                            dome.addQuadCurve(to: _ep(-8.4, -95.4), control: _ep(0, -94.4))
                            dome.closeSubpath()
                            head.fill(dome, with: .linearGradient(Gradient(colors: [Color(hex: 0x4D5A40), Color(hex: 0x333E2A), Color(hex: 0x1E2518)]), startPoint: _ep(-6, -103), endPoint: _ep(5, -95)))
                            head.stroke(dome, with: .color(outline), lineWidth: lw)

                            var hband = Path()
                            hband.move(to: _ep(-7.8, -101.2))
                            hband.addQuadCurve(to: _ep(7.8, -101.2), control: _ep(0, -102.6))
                            head.stroke(hband, with: .color(Color(hex: 0x667350).opacity(0.6)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))

                            let goggles = Path(roundedRect: CGRect(x: -6.4, y: -100.0, width: 12.8, height: 3.6), cornerRadius: 1.7)
                            head.fill(goggles, with: .color(Color(hex: 0x1C2118)))
                            head.stroke(goggles, with: .color(outline.opacity(0.8)), lineWidth: lw * 0.7)
                            for lx: CGFloat in [-5.3, 0.6] {
                                let lens = Path(roundedRect: CGRect(x: lx, y: -99.5, width: 4.8, height: 2.6), cornerRadius: 1.1)
                                head.fill(lens, with: .linearGradient(Gradient(colors: [Color(hex: 0x35565C), Color(hex: 0x172B2F)]), startPoint: _ep(lx, -99.6), endPoint: _ep(lx + 4.8, -96.8)))
                                head.fill(Path(ellipseIn: CGRect(x: lx + 0.8, y: -99.2, width: 1.8, height: 0.8)), with: .color(.white.opacity(0.35)))
                            }
                            let rim = Path(roundedRect: CGRect(x: -8.9, y: -96.1, width: 17.8, height: 1.9), cornerRadius: 0.9)
                            head.fill(rim, with: .color(Color(hex: 0x222A1B)))
                            head.stroke(rim, with: .color(outline), lineWidth: lw * 0.7)
                            head.fill(Path(roundedRect: CGRect(x: -1.6, y: -102.4, width: 3.2, height: 2.6), cornerRadius: 0.8), with: .color(Color(hex: 0x1B2017)))
                            var chin = Path()
                            chin.move(to: _ep(-6.9, -94.6))
                            chin.addQuadCurve(to: _ep(-2.6, -86.6), control: _ep(-6.4, -88.4))
                            chin.move(to: _ep(6.9, -94.6))
                            chin.addQuadCurve(to: _ep(2.6, -86.6), control: _ep(6.4, -88.4))
                            head.stroke(chin, with: .color(Color(hex: 0x1B2017)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
                        }

                        // ---- Rifle aimed toward the player ----
                        let stockP = _ep(15.8, -70.8)
                        let rifleAngle = atan2(4.6, -18.2)
                        upper.drawLayer { gun in
                            gun.translateBy(x: stockP.x, y: stockP.y)
                            gun.rotate(by: .radians(Double(rifleAngle) - rec * 0.055))
                            gun.translateBy(x: CGFloat(rec) * 1.5, y: 0)

                            var stock = Path()
                            stock.move(to: _ep(0, -2.6))
                            stock.addQuadCurve(to: _ep(0, 2.6), control: _ep(-1.0, 0))
                            stock.addLine(to: _ep(4.4, 2.8))
                            stock.addLine(to: _ep(4.4, -2.8))
                            stock.closeSubpath()
                            gun.fill(stock, with: .linearGradient(Gradient(colors: [Color(hex: 0x2E312B), gunDark]), startPoint: _ep(0, 3), endPoint: _ep(4, -3)))
                            gun.stroke(stock, with: .color(outline), lineWidth: 0.7)

                            let receiver = Path(roundedRect: CGRect(x: 4.0, y: -2.8, width: 7.2, height: 5.6), cornerRadius: 1.1)
                            gun.fill(receiver, with: .linearGradient(Gradient(colors: [gunLight, gunBody, gunDark]), startPoint: _ep(6, 3), endPoint: _ep(6, -3)))
                            gun.stroke(receiver, with: .color(outline), lineWidth: 0.7)
                            gun.fill(Path(roundedRect: CGRect(x: 7.0, y: 0.5, width: 2.3, height: 1.3), cornerRadius: 0.4), with: .color(Color(hex: 0x0B0C0A)))

                            var grip = Path()
                            grip.move(to: _ep(4.6, -2.6))
                            grip.addLine(to: _ep(7.0, -2.6))
                            grip.addLine(to: _ep(6.4, -6.8))
                            grip.addLine(to: _ep(3.8, -6.4))
                            grip.closeSubpath()
                            gun.fill(grip, with: .color(gunDark))
                            gun.stroke(grip, with: .color(outline), lineWidth: 0.6)
                            var tg = Path()
                            tg.move(to: _ep(6.6, -2.5))
                            tg.addQuadCurve(to: _ep(8.6, -3.6), control: _ep(8.0, -4.9))
                            gun.stroke(tg, with: .color(gunBody), style: StrokeStyle(lineWidth: 0.7, lineCap: .round))

                            var mag = Path()
                            mag.move(to: _ep(7.7, -2.4))
                            mag.addQuadCurve(to: _ep(9.7, -10.8), control: _ep(10.0, -6.3))
                            mag.addLine(to: _ep(12.4, -10.3))
                            mag.addQuadCurve(to: _ep(10.8, -2.4), control: _ep(12.0, -6.3))
                            mag.closeSubpath()
                            gun.fill(mag, with: .linearGradient(Gradient(colors: [Color(hex: 0x3B3325), Color(hex: 0x231E15)]), startPoint: _ep(9, -3), endPoint: _ep(12, -10)))
                            gun.stroke(mag, with: .color(outline), lineWidth: 0.7)

                            let handguard = Path(roundedRect: CGRect(x: 11.0, y: -2.5, width: 5.0, height: 5.0), cornerRadius: 1.2)
                            gun.fill(handguard, with: .linearGradient(Gradient(colors: [gunBody, Color(hex: 0x191B17)]), startPoint: _ep(12, 2.5), endPoint: _ep(12, -2.5)))
                            gun.stroke(handguard, with: .color(outline), lineWidth: 0.7)
                            for i in 0..<5 {
                                let x = 11.4 + CGFloat(i) * 0.9
                                gun.fill(Path(CGRect(x: x, y: 2.4, width: 0.5, height: 0.8)), with: .color(gunEdge.opacity(0.55)))
                            }
                            for i in 0..<3 {
                                let x = 11.8 + CGFloat(i) * 1.3
                                gun.fill(Path(roundedRect: CGRect(x: x, y: -0.6, width: 0.8, height: 1.2), cornerRadius: 0.3), with: .color(Color(hex: 0x0B0C0A)))
                            }

                            let barrel = Path(roundedRect: CGRect(x: 15.8, y: -0.9, width: 3.0, height: 1.8), cornerRadius: 0.6)
                            gun.fill(barrel, with: .color(gunLight))
                            gun.stroke(barrel, with: .color(outline.opacity(0.6)), lineWidth: 0.5)
                            gun.fill(Path(roundedRect: CGRect(x: 15.9, y: -1.9, width: 1.0, height: 3.8), cornerRadius: 0.4), with: .color(gunDark))
                            gun.fill(Path(roundedRect: CGRect(x: 17.1, y: 0.9, width: 0.7, height: 2.2), cornerRadius: 0.3), with: .color(gunDark))
                            let brake = Path(roundedRect: CGRect(x: 18.6, y: -1.4, width: 1.5, height: 2.8), cornerRadius: 0.5)
                            gun.fill(brake, with: .color(gunDark))
                            gun.stroke(brake, with: .color(outline.opacity(0.6)), lineWidth: 0.5)

                            gun.fill(Path(roundedRect: CGRect(x: 5.6, y: 2.7, width: 3.8, height: 1.2), cornerRadius: 0.5), with: .color(gunBody))
                            let housing = Path(roundedRect: CGRect(x: 5.0, y: 3.8, width: 5.0, height: 3.0), cornerRadius: 0.9)
                            gun.fill(housing, with: .color(gunDark))
                            gun.stroke(housing, with: .color(outline), lineWidth: 0.6)
                            gun.fill(Path(roundedRect: CGRect(x: 5.8, y: 4.4, width: 3.4, height: 1.8), cornerRadius: 0.5), with: .color(Color(hex: 0x24403F)))
                            gun.fill(Path(ellipseIn: CGRect(x: 7.1, y: 4.95, width: 0.9, height: 0.9)), with: .color(Color(hex: 0xFF5346)))

                            let gripHand = Path(ellipseIn: CGRect(x: 3.6, y: -6.2, width: 5.4, height: 4.6))
                            gun.fill(gripHand, with: .color(glove))
                            gun.stroke(gripHand, with: .color(outline), lineWidth: 0.6)
                            for i in 0..<3 {
                                gun.fill(Path(roundedRect: CGRect(x: 4.6 + CGFloat(i) * 0.2, y: -6.8 + CGFloat(i) * 0.9, width: 3.6, height: 1.0), cornerRadius: 0.5), with: .color(Color(hex: 0x33392D)))
                            }
                            let supportHand = Path(ellipseIn: CGRect(x: 11.6, y: -4.6, width: 4.8, height: 4.0))
                            gun.fill(supportHand, with: .color(glove))
                            gun.stroke(supportHand, with: .color(outline), lineWidth: 0.6)
                            for i in 0..<3 {
                                gun.fill(Path(roundedRect: CGRect(x: 11.9 + CGFloat(i) * 1.1, y: -2.9, width: 1.0, height: 2.8), cornerRadius: 0.5), with: .color(Color(hex: 0x33392D)))
                            }

                            if firing {
                                let muzzle = _ep(20.4, 0)
                                let flicker = CGFloat(sin(t * 80.0))
                                gun.fill(
                                    Path(ellipseIn: CGRect(x: muzzle.x - 11, y: muzzle.y - 11, width: 22, height: 22)),
                                    with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE0A0).opacity(0.85), Color(hex: 0xFFB347).opacity(0.25), .clear]), center: muzzle, startRadius: 0, endRadius: 11)
                                )
                                SceneArt.muzzleFlashStar(in: &gun, at: muzzle, radius: 9.5 + flicker * 2.0, color: Color(hex: 0xFFCB63))
                                SceneArt.muzzleFlashStar(in: &gun, at: muzzle, radius: 4.6 + flicker * 0.8, color: Color(hex: 0xFFF5DA))
                            }
                            if rec > 0.05 && rec < 0.98 {
                                let age = CGFloat(1 - rec)
                                for i in 0..<3 {
                                    let r = 1.8 + age * 4.5 + CGFloat(i) * 0.8
                                    let sx = 20.6 + age * 3.5 + CGFloat(i) * 1.2
                                    let sy = 0.6 + age * 4.0 + CGFloat(i) * 2.2
                                    gun.fill(Path(ellipseIn: CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2)), with: .color(Color(hex: 0xD8D4C8).opacity(Double(0.22 * (1 - age)))))
                                }
                            }
                        }
                    }

                    // ---- Hit flash glow & aim ring ----
                    if flash > 0.01 {
                        let glow = Path(ellipseIn: CGRect(x: -20, y: -84, width: 40, height: 44))
                        body.fill(glow, with: .radialGradient(Gradient(colors: [Color.white.opacity(0.42 * flash), Color(hex: 0xFFE2B0).opacity(0.18 * flash), .clear]), center: _ep(0, -64), startRadius: 0, endRadius: 26))
                    }
                    if hitRatio > 0 {
                        let center = _ep(0, -64)
                        let rx = 100 * hitRatio * 0.52
                        let ry = 100 * hitRatio * 0.66
                        let ring = Path(ellipseIn: CGRect(x: center.x - rx, y: center.y - ry, width: rx * 2, height: ry * 2))
                        body.stroke(ring, with: .color(Palette.red.opacity(0.9)), style: StrokeStyle(lineWidth: 1.9, dash: [4.5, 3.0]))
                        body.stroke(Path(ellipseIn: CGRect(x: center.x - rx * 0.55, y: center.y - ry * 0.55, width: rx * 1.1, height: ry * 1.1)), with: .color(Palette.red.opacity(0.35)), lineWidth: 1.3)
                        body.fill(Path(ellipseIn: CGRect(x: center.x - 2.2, y: center.y - 2.2, width: 4.4, height: 4.4)), with: .color(Palette.red))
                    }

                    // ---- HP bar above the target ----
                    if hpRatio >= 0 {
                        let clamped = max(0, min(1, hpRatio))
                        let barW: CGFloat = 34
                        let barH: CGFloat = 3.8
                        let bx = -barW / 2
                        let by: CGFloat = -113.0
                        let plate = Path(roundedRect: CGRect(x: bx - 1.6, y: by - 1.6, width: barW + 3.2, height: barH + 3.2), cornerRadius: 2.4)
                        body.fill(plate, with: .color(Color.black.opacity(0.62)))
                        body.stroke(plate, with: .color(Color.white.opacity(0.3)), lineWidth: 0.6)
                        if clamped > 0.001 {
                            let fillW = barW * clamped
                            let fillPath = Path(roundedRect: CGRect(x: bx, y: by, width: fillW, height: barH), cornerRadius: 1.6)
                            let barColor: Color = clamped > 0.5 ? Color(hex: 0x47D98A) : (clamped > 0.25 ? Color(hex: 0xF2C14E) : Color(hex: 0xFF4D4D))
                            body.fill(fillPath, with: .color(barColor))
                            body.fill(Path(roundedRect: CGRect(x: bx + 0.4, y: by + 0.4, width: max(0, fillW - 0.8), height: 1.1), cornerRadius: 0.55), with: .color(Color.white.opacity(0.22)))
                        }
                        for i in 1..<4 {
                            let tx = bx + barW * CGFloat(i) / 4
                            body.fill(Path(CGRect(x: tx - 0.25, y: by, width: 0.5, height: barH)), with: .color(Color.black.opacity(0.45)))
                        }
                        body.draw(
                            Text("\(Int((clamped * 100).rounded())) HP")
                                .font(.system(size: 7.0, weight: .heavy, design: .rounded))
                                .foregroundColor(Color.white.opacity(0.94)),
                            at: _ep(0, by - 8.6)
                        )
                    }
                }
            }
        }
    }

    private static func drawKneePad(in ctx: inout GraphicsContext, at knee: CGPoint, outline: Color, lw: CGFloat) {
        let pad = Path(roundedRect: CGRect(x: knee.x - 4.2, y: knee.y - 4.0, width: 8.4, height: 7.4), cornerRadius: 2.6)
        ctx.fill(pad, with: .linearGradient(Gradient(colors: [Color(hex: 0x3B3F35), Color(hex: 0x20231C)]), startPoint: _ep(knee.x, knee.y - 4), endPoint: _ep(knee.x, knee.y + 4)))
        ctx.stroke(pad, with: .color(outline), lineWidth: lw * 0.8)
        ctx.fill(Path(roundedRect: CGRect(x: knee.x - 4.6, y: knee.y - 0.8, width: 9.2, height: 1.2), cornerRadius: 0.5), with: .color(Color(hex: 0x14160F).opacity(0.8)))
    }

    private static func drawBoot(in ctx: inout GraphicsContext, at ankle: CGPoint, outline: Color, lw: CGFloat, color: Color) {
        let rect = CGRect(x: ankle.x - 5.4, y: ankle.y - 1.4, width: 10.8, height: 6.2)
        let boot = Path(roundedRect: rect, cornerRadius: 2.2)
        ctx.fill(boot, with: .linearGradient(Gradient(colors: [Color(hex: 0x2B2D25), color]), startPoint: _ep(ankle.x, ankle.y - 1.4), endPoint: _ep(ankle.x, ankle.y + 4.8)))
        ctx.stroke(boot, with: .color(outline), lineWidth: lw)
        ctx.fill(Path(roundedRect: CGRect(x: ankle.x - 5.4, y: ankle.y + 3.2, width: 10.8, height: 1.8), cornerRadius: 0.8), with: .color(Color.black.opacity(0.6)))
        ctx.fill(Path(roundedRect: CGRect(x: ankle.x - 4.4, y: ankle.y - 0.9, width: 8.8, height: 1.3), cornerRadius: 0.6), with: .color(Color.white.opacity(0.09)))
        for i in 0..<2 {
            ctx.fill(Path(roundedRect: CGRect(x: ankle.x - 2.2, y: ankle.y + 1.0 + CGFloat(i) * 1.2, width: 4.4, height: 0.6), cornerRadius: 0.3), with: .color(Color(hex: 0x55584A).opacity(0.7)))
        }
    }
}
