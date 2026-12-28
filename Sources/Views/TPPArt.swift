import SwiftUI

private func _tp(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

private func _tlimb(_ ctx: inout GraphicsContext, _ points: [CGPoint], width: CGFloat, color: Color, outline: Color, outlineWidth: CGFloat) {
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
    // MARK: - Player dispatcher

    static func drawPlayer(in context: inout GraphicsContext, size: CGSize, mode: String, anim: PlayerAnimation) {
        if mode == "fpp" {
            drawFPVGun(in: &context, size: size, anim: anim)
        } else {
            drawTPPPlayer(in: &context, size: size, anim: anim)
        }
    }

    // MARK: - TPP (over-the-shoulder back view)

    private static func drawTPPPlayer(in ctx: inout GraphicsContext, size: CGSize, anim a: PlayerAnimation) {
        let t = a.time
        let h = size.height * 0.84
        let s = h / 100.0
        let tc = CGFloat(t)
        let look = CGFloat(a.lookYaw)
        let strafe = CGFloat(a.strafe)
        let move = CGFloat(max(0, min(1, a.move)))
        let rec = CGFloat(max(0, min(1, a.recoil)))
        let breath = CGFloat(sin(t * 1.85)) * 0.55
        let sway = CGFloat(sin(t * 0.85))
        let stepPhase = tc * 10.5
        let step = sin(stepPhase)
        let stepL = max(0, step) * move
        let stepR = max(0, -step) * move
        let bob = -abs(sin(stepPhase)) * 1.5 * move
        let cx = size.width * 0.5 - h * 0.36 - look * h * 0.012
        let baseY = size.height + h * 0.14

        let outline = Color.black.opacity(0.5)
        let lw: CGFloat = 0.85
        let pants = Color(hex: 0x3F4933)
        let pantsDark = Color(hex: 0x2D3525)
        let boots = Color(hex: 0x161712)
        let skin = Color(hex: 0xBE9475)
        let glove = Color(hex: 0x20241C)
        let jacketShade = Color(hex: 0x353D2A)

        ctx.drawLayer { layer in
            layer.translateBy(x: cx + sway * 0.8 * s, y: baseY + (bob + breath * 0.25) * s)
            layer.rotate(by: .degrees(Double(look * 1.6 + strafe * 2.0)))
            layer.scaleBy(x: s, y: s)

            // ---- Legs (back view) ----
            let legInputs: [(CGFloat, CGFloat)] = [(-1, stepL), (1, stepR)]
            for (side, lift) in legInputs {
                let hip = _tp(side * 6.8, -51)
                let knee = _tp(side * (8.0 + strafe * 0.6) - lift * side * 0.6, -26.5 - lift * 4.2)
                let ankle = _tp(side * 7.2 + strafe * 1.2 - lift * side * 1.0, -5.8 - lift * 2.2)
                _tlimb(&layer, [hip, knee], width: 11.4, color: pants, outline: outline, outlineWidth: lw)
                _tlimb(&layer, [knee, ankle], width: 9.6, color: pantsDark, outline: outline, outlineWidth: lw)
                layer.fill(Path(roundedRect: CGRect(x: knee.x - 5.0, y: knee.y - 1.2, width: 10.0, height: 1.6), cornerRadius: 0.8), with: .color(Color(hex: 0x1A1D16).opacity(0.75)))
                // Boot heel
                let bootRect = CGRect(x: ankle.x - 5.4, y: ankle.y - 1.6, width: 10.8, height: 7.0)
                let boot = Path(roundedRect: bootRect, cornerRadius: 2.3)
                layer.fill(boot, with: .linearGradient(Gradient(colors: [Color(hex: 0x2A2C25), boots]), startPoint: _tp(ankle.x, ankle.y - 1.6), endPoint: _tp(ankle.x, ankle.y + 5.4)))
                layer.stroke(boot, with: .color(outline), lineWidth: lw)
                layer.fill(Path(roundedRect: CGRect(x: ankle.x - 5.4, y: ankle.y + 3.6, width: 10.8, height: 1.9), cornerRadius: 0.8), with: .color(Color.black.opacity(0.6)))
                layer.fill(Path(roundedRect: CGRect(x: ankle.x - 4.4, y: ankle.y - 1.1, width: 8.8, height: 1.4), cornerRadius: 0.7), with: .color(Color.white.opacity(0.08)))
            }

            // ---- Hips & belt ----
            let hips = Path(roundedRect: CGRect(x: -15.5, y: -57, width: 31, height: 12), cornerRadius: 4)
            layer.fill(hips, with: .linearGradient(Gradient(colors: [Color(hex: 0x444E37), pantsDark]), startPoint: _tp(0, -57), endPoint: _tp(0, -45)))
            layer.stroke(hips, with: .color(outline), lineWidth: lw)

            let belt = Path(roundedRect: CGRect(x: -16.2, y: -57.6, width: 32.4, height: 4.6), cornerRadius: 1.8)
            layer.fill(belt, with: .color(Color(hex: 0x1E211A)))
            layer.stroke(belt, with: .color(outline), lineWidth: lw * 0.8)
            for px: CGFloat in [-11.5, -3.6, 4.4] {
                let pouch = Path(roundedRect: CGRect(x: px, y: -55.6, width: 6.8, height: 7.4), cornerRadius: 1.6)
                layer.fill(pouch, with: .color(Color(hex: 0x2A2F24)))
                layer.stroke(pouch, with: .color(outline.opacity(0.8)), lineWidth: lw * 0.7)
            }

            // ---- Upper body (rotates around the waist) ----
            layer.drawLayer { upper in
                upper.translateBy(x: sway * 0.5, y: -52)
                upper.rotate(by: .degrees(Double(look * 3.0 + strafe * 2.5 - rec * 1.8)))
                upper.translateBy(x: 0, y: 52)
                upper.translateBy(x: 0, y: -rec * 1.1)

                drawTPPUpperBody(in: &upper, look: look, breath: breath, rec: rec, firing: a.firing, time: t, outline: outline, lw: lw, skin: skin, glove: glove, jacketShade: jacketShade)
            }
        }
    }

    private static func drawTPPUpperBody(in ctx: inout GraphicsContext, look: CGFloat, breath: CGFloat, rec: CGFloat, firing: Bool, time: Double, outline: Color, lw: CGFloat, skin: Color, glove: Color, jacketShade: Color) {
        let tc = CGFloat(time)

        // ---- Torso (back) ----
        var torso = Path()
        torso.move(to: _tp(-14.5, -54))
        torso.addQuadCurve(to: _tp(-19.5, -72), control: _tp(-20.5, -62))
        torso.addQuadCurve(to: _tp(-18.5, -83), control: _tp(-22.5, -79))
        torso.addQuadCurve(to: _tp(18.5, -83), control: _tp(0, -88))
        torso.addQuadCurve(to: _tp(19.5, -72), control: _tp(22.5, -79))
        torso.addQuadCurve(to: _tp(14.5, -54), control: _tp(20.5, -62))
        torso.closeSubpath()
        ctx.fill(torso, with: .linearGradient(Gradient(colors: [Color(hex: 0x545F40), Color(hex: 0x414B33), Color(hex: 0x2C3323)]), startPoint: _tp(0, -86), endPoint: _tp(0, -52)))
        ctx.stroke(torso, with: .color(outline), lineWidth: lw)

        // Shirt folds
        var fold = Path()
        fold.move(to: _tp(-17.5, -64))
        fold.addQuadCurve(to: _tp(-15.0, -55), control: _tp(-16.8, -59))
        ctx.stroke(fold, with: .color(Color.black.opacity(0.25)), style: StrokeStyle(lineWidth: 1.0, lineCap: .round))

        // ---- Arms (reaching forward, drawn behind the pack) ----
        let leftShoulder = _tp(-19.5, -79.5 + breath * 0.2)
        let leftElbow = _tp(-26.0 + look * 0.8, -67.5 - rec * 1.4)
        let leftCuff = _tp(-22.0 + look * 0.8, -63.8 - rec * 1.0)
        _tlimb(&ctx, [leftShoulder, leftElbow, leftCuff], width: 8.8, color: jacketShade, outline: outline, outlineWidth: lw)
        let leftHand = _tp(-10.0, -62.8 - rec * 0.8)
        _tlimb(&ctx, [leftCuff, leftHand], width: 4.8, color: skin, outline: outline, outlineWidth: lw * 0.8)
        // Rolled cuff
        ctx.fill(Path(ellipseIn: CGRect(x: leftCuff.x - 2.4, y: leftCuff.y - 4.4, width: 6.4, height: 4.2)), with: .color(Color(hex: 0x5C6847)))
        // Left elbow pad
        let leftPad = Path(roundedRect: CGRect(x: leftElbow.x - 4.1, y: leftElbow.y - 4.6, width: 8.2, height: 8.6), cornerRadius: 3.0)
        ctx.fill(leftPad, with: .color(Color(hex: 0x22261E)))
        ctx.stroke(leftPad, with: .color(outline), lineWidth: lw * 0.8)

        let rightShoulder = _tp(19.5, -79.5 + breath * 0.2)
        let rightElbow = _tp(26.8 - look * 0.6 + rec * 1.2, -67.5 - rec * 0.8)
        let rightCuff = _tp(23.6 + rec * 0.6, -63.0 - rec * 1.0)
        _tlimb(&ctx, [rightShoulder, rightElbow, rightCuff], width: 9.0, color: jacketShade, outline: outline, outlineWidth: lw)
        let rightHand = _tp(14.2 + rec * 0.8, -59.8 - rec * 1.4)
        _tlimb(&ctx, [rightCuff, rightHand], width: 4.8, color: skin, outline: outline, outlineWidth: lw * 0.8)
        ctx.fill(Path(ellipseIn: CGRect(x: rightCuff.x - 2.4, y: rightCuff.y - 4.4, width: 6.4, height: 4.2)), with: .color(Color(hex: 0x5C6847)))
        let rightPad = Path(roundedRect: CGRect(x: rightElbow.x - 4.1, y: rightElbow.y - 4.6, width: 8.2, height: 8.6), cornerRadius: 3.0)
        ctx.fill(rightPad, with: .color(Color(hex: 0x22261E)))
        ctx.stroke(rightPad, with: .color(outline), lineWidth: lw * 0.8)

        // Gloves (mostly hidden behind the pack)
        ctx.fill(Path(ellipseIn: CGRect(x: leftHand.x - 3.4, y: leftHand.y - 3.2, width: 6.8, height: 6.6)), with: .color(glove))
        ctx.fill(Path(ellipseIn: CGRect(x: rightHand.x - 3.6, y: rightHand.y - 3.6, width: 7.2, height: 7.2)), with: .color(glove))

        // ---- Backpack (level 2/3) ----
        // Shoulder straps peeking over the shoulders
        for sx: CGFloat in [-12.2, 8.4] {
            var strap = Path()
            strap.move(to: _tp(sx, -80.5))
            strap.addQuadCurve(to: _tp(sx + 1.8, -86.5), control: _tp(sx - 0.6, -84.0))
            ctx.stroke(strap, with: .color(Color(hex: 0x1E2318)), style: StrokeStyle(lineWidth: 4.4, lineCap: .round))
            ctx.stroke(strap, with: .color(outline.opacity(0.5)), style: StrokeStyle(lineWidth: 0.7, lineCap: .round))
        }
        // Rolled sleeping mat on top
        let mat = Path(roundedRect: CGRect(x: -12.5, y: -86.0, width: 25, height: 5.4), cornerRadius: 2.7)
        ctx.fill(mat, with: .linearGradient(Gradient(colors: [Color(hex: 0x7B7A52), Color(hex: 0x565438), Color(hex: 0x393823)]), startPoint: _tp(0, -86), endPoint: _tp(0, -80.6)))
        ctx.stroke(mat, with: .color(outline), lineWidth: lw)
        for ex: CGFloat in [-11.0, 9.6] {
            ctx.fill(Path(ellipseIn: CGRect(x: ex, y: -84.8, width: 2.8, height: 3.2)), with: .color(Color(hex: 0x2E2D1D)))
        }

        // Main pack body
        let packRect = CGRect(x: -13.5, y: -82.5, width: 27, height: 27)
        let packPath = Path(roundedRect: packRect, cornerRadius: 5)
        ctx.fill(packPath, with: .linearGradient(Gradient(colors: [Color(hex: 0x806746), Color(hex: 0x614C32), Color(hex: 0x493825)]), startPoint: _tp(-13, -82), endPoint: _tp(13, -56)))
        ctx.stroke(packPath, with: .color(outline), lineWidth: lw)

        // Top flap
        let flap = Path(roundedRect: CGRect(x: -13.5, y: -82.5, width: 27, height: 9.6), cornerRadius: 5)
        ctx.fill(flap, with: .linearGradient(Gradient(colors: [Color(hex: 0x927853), Color(hex: 0x6E573A)]), startPoint: _tp(0, -82.5), endPoint: _tp(0, -73)))
        ctx.stroke(flap, with: .color(outline.opacity(0.8)), lineWidth: lw * 0.8)
        // Flap straps & buckles
        for sx: CGFloat in [-6.8, 4.2] {
            ctx.fill(Path(roundedRect: CGRect(x: sx, y: -82.5, width: 2.6, height: 17), cornerRadius: 1.0), with: .color(Color(hex: 0x2B261C)))
            let buckle = Path(roundedRect: CGRect(x: sx - 0.9, y: -73.5, width: 4.4, height: 3.2), cornerRadius: 1.0)
            ctx.fill(buckle, with: .color(Color(hex: 0x9A9583)))
            ctx.fill(Path(roundedRect: CGRect(x: sx + 0.3, y: -72.8, width: 2.0, height: 1.8), cornerRadius: 0.5), with: .color(Color(hex: 0x2B261C)))
        }
        // Front pocket
        let pocket = Path(roundedRect: CGRect(x: -9.2, y: -68.0, width: 18.4, height: 11.2), cornerRadius: 3)
        ctx.fill(pocket, with: .linearGradient(Gradient(colors: [Color(hex: 0x74603F), Color(hex: 0x5A4830)]), startPoint: _tp(0, -68), endPoint: _tp(0, -57)))
        ctx.stroke(pocket, with: .color(outline.opacity(0.75)), lineWidth: lw * 0.8)
        // Pocket zipper
        var zip = Path()
        zip.move(to: _tp(-7.4, -66.4))
        zip.addLine(to: _tp(7.4, -66.4))
        ctx.stroke(zip, with: .color(Color(hex: 0x2A2318).opacity(0.8)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))
        ctx.fill(Path(roundedRect: CGRect(x: 5.8, y: -67.0, width: 1.6, height: 2.2), cornerRadius: 0.5), with: .color(Color(hex: 0xB1AB98)))
        // MOLLE webbing lines on the pocket
        for yy: CGFloat in [-63.4, -60.8] {
            ctx.fill(Path(roundedRect: CGRect(x: -8.0, y: yy, width: 16.0, height: 1.0), cornerRadius: 0.4), with: .color(Color(hex: 0x2E2417).opacity(0.55)))
        }
        // Side compression straps and buckles
        for (sy, side) in [(CGFloat(-72.5), CGFloat(-1)), (CGFloat(-63.0), CGFloat(-1)), (CGFloat(-72.5), CGFloat(1)), (CGFloat(-63.0), CGFloat(1))] {
            let sx = side < 0 ? CGFloat(-14.2) : CGFloat(11.0)
            let seg = Path(roundedRect: CGRect(x: sx, y: sy, width: 3.2, height: 2.0), cornerRadius: 0.7)
            ctx.fill(seg, with: .color(Color(hex: 0x2B261C)))
        }
        // Vertical side pouch (right)
        let sidePack = Path(roundedRect: CGRect(x: 10.2, y: -68, width: 5.4, height: 12.5), cornerRadius: 1.8)
        ctx.fill(sidePack, with: .color(Color(hex: 0x5C4930)))
        ctx.stroke(sidePack, with: .color(outline.opacity(0.8)), lineWidth: lw * 0.7)
        // Radio on left shoulder strap
        let radio = Path(roundedRect: CGRect(x: -15.6, y: -79.6, width: 4.4, height: 8.0), cornerRadius: 1.2)
        ctx.fill(radio, with: .color(Color(hex: 0x1C2019)))
        ctx.stroke(radio, with: .color(outline.opacity(0.8)), lineWidth: lw * 0.7)
        ctx.fill(Path(roundedRect: CGRect(x: -14.7, y: -77.6, width: 2.6, height: 1.6), cornerRadius: 0.4), with: .color(Color(hex: 0x5B6B4A)))
        var ant = Path()
        ant.move(to: _tp(-13.4, -79.6))
        ant.addLine(to: _tp(-14.6, -93.0))
        ctx.stroke(ant, with: .color(Color(hex: 0x15170F)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))

        // Shoulder caps
        for (sh, side) in [(leftShoulder, CGFloat(-1)), (rightShoulder, CGFloat(1))] {
            let cap = Path(ellipseIn: CGRect(x: sh.x + side * 0.2 - 5.0, y: sh.y - 5.1, width: 10.2, height: 10.4))
            ctx.fill(cap, with: .linearGradient(Gradient(colors: [Color(hex: 0x5A6545), Color(hex: 0x3A4430)]), startPoint: _tp(sh.x, sh.y - 5), endPoint: _tp(sh.x, sh.y + 5)))
            ctx.stroke(cap, with: .color(outline), lineWidth: lw)
        }

        // ---- Head / helmet (back view) ----
        let neck = Path(roundedRect: CGRect(x: -3.8, y: -88.8, width: 7.6, height: 8.5), cornerRadius: 2.4)
        ctx.fill(neck, with: .linearGradient(Gradient(colors: [Color(hex: 0x87654B), Color(hex: 0xBE9475)]), startPoint: _tp(0, -88), endPoint: _tp(0, -80)))
        ctx.stroke(neck, with: .color(outline), lineWidth: lw * 0.8)

        ctx.drawLayer { head in
            head.translateBy(x: look * 1.9, y: breath * 0.25 - rec * 0.4)
            head.translateBy(x: 0, y: -88)
            head.scaleBy(x: 0.93, y: 0.93)
            head.rotate(by: .degrees(Double(look * 3.5)))
            head.translateBy(x: 0, y: 88)

            // Helmet dome
            var dome = Path()
            dome.move(to: _tp(-10.2, -88.2))
            dome.addCurve(to: _tp(-9.8, -97.5), control1: _tp(-10.8, -91), control2: _tp(-10.8, -95))
            dome.addCurve(to: _tp(0, -103.6), control1: _tp(-9.4, -101.5), control2: _tp(-4.6, -103.6))
            dome.addCurve(to: _tp(9.8, -97.5), control1: _tp(4.6, -103.6), control2: _tp(9.4, -101.5))
            dome.addCurve(to: _tp(10.2, -88.2), control1: _tp(10.8, -95), control2: _tp(10.8, -91))
            dome.addQuadCurve(to: _tp(-10.2, -88.2), control: _tp(0, -86.2))
            dome.closeSubpath()
            head.fill(dome, with: .linearGradient(Gradient(colors: [Color(hex: 0x525E42), Color(hex: 0x343E2B), Color(hex: 0x1F2619)]), startPoint: _tp(-6, -103), endPoint: _tp(6, -87)))
            head.stroke(dome, with: .color(outline), lineWidth: lw)

            // Camo cover bands
            var band1 = Path()
            band1.move(to: _tp(-9.2, -99.5))
            band1.addQuadCurve(to: _tp(9.2, -99.5), control: _tp(0, -97.9))
            head.stroke(band1, with: .color(Color(hex: 0x677450).opacity(0.55)), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
            var band2 = Path()
            band2.move(to: _tp(-9.9, -92.8))
            band2.addQuadCurve(to: _tp(9.9, -92.8), control: _tp(0, -91.4))
            head.stroke(band2, with: .color(Color(hex: 0x1F2619).opacity(0.55)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))

            // Goggle strap
            var gstrap = Path()
            gstrap.move(to: _tp(-10.0, -94.2))
            gstrap.addQuadCurve(to: _tp(10.0, -94.2), control: _tp(0, -92.5))
            head.stroke(gstrap, with: .color(Color(hex: 0x171B13)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            head.fill(Path(roundedRect: CGRect(x: -1.8, y: -95.8, width: 3.6, height: 3.8), cornerRadius: 1.0), with: .color(Color(hex: 0x2C3029)))

            // Rim
            let rim = Path(roundedRect: CGRect(x: -10.9, y: -89.4, width: 21.8, height: 3.4), cornerRadius: 1.5)
            head.fill(rim, with: .color(Color(hex: 0x232A1C)))
            head.stroke(rim, with: .color(outline), lineWidth: lw)

            // Headset ear cups
            for ex: CGFloat in [-11.9, 8.3] {
                let cup = Path(roundedRect: CGRect(x: ex, y: -95.6, width: 3.6, height: 7.2), cornerRadius: 1.6)
                head.fill(cup, with: .color(Color(hex: 0x1B1F17)))
                head.stroke(cup, with: .color(outline), lineWidth: lw * 0.7)
            }

            // Highlight + NVG mount + hair at the nape
            head.fill(Path(ellipseIn: CGRect(x: -5.5, y: -101.8, width: 7.5, height: 3.2)), with: .color(Color.white.opacity(0.10)))
            let nvg = Path(roundedRect: CGRect(x: -2.0, y: -104.9, width: 4.0, height: 3.4), cornerRadius: 1), nvgPath = nvg
            head.fill(nvgPath, with: .color(Color(hex: 0x1D2218)))
            head.stroke(nvgPath, with: .color(outline.opacity(0.7)), lineWidth: lw * 0.6)
            head.fill(Path(roundedRect: CGRect(x: -4.2, y: -89.2, width: 8.4, height: 1.8), cornerRadius: 0.8), with: .color(Color(hex: 0x2A2018).opacity(0.85)))
        }

        // ---- Rifle held across the front (barrel visible over the right shoulder) ----
        let gunPivot = _tp(11.0 + look * 0.6 - rec * 0.5, -62.0 + rec * 1.2)
        ctx.drawLayer { gun in
            gun.translateBy(x: gunPivot.x, y: gunPivot.y)
            gun.rotate(by: .degrees(Double(-50.0 - look * 2.5 - rec * 5.0)))
            gun.scaleBy(x: 1.35, y: 1.35)

            let gunDark = Color(hex: 0x141613)
            let gunBody = Color(hex: 0x242723)
            let gunLight = Color(hex: 0x3C413A)
            let gunEdge = Color(hex: 0x5D6459)

            // Stock
            var stock = Path()
            stock.move(to: _tp(-17.5, -2.4))
            stock.addLine(to: _tp(-8.5, -2.0))
            stock.addLine(to: _tp(-8.5, 2.0))
            stock.addLine(to: _tp(-15.5, 3.4))
            stock.addQuadCurve(to: _tp(-17.8, 1.2), control: _tp(-18.2, 3.2))
            stock.closeSubpath()
            gun.fill(stock, with: .linearGradient(Gradient(colors: [gunBody, gunDark]), startPoint: _tp(-17, -3), endPoint: _tp(-8, 4)))
            gun.stroke(stock, with: .color(outline), lineWidth: lw * 0.8)
            gun.fill(Path(roundedRect: CGRect(x: -18.4, y: -2.4, width: 1.6, height: 5.2), cornerRadius: 0.6), with: .color(Color(hex: 0x0E0F0D)))

            // Receiver
            let receiver = Path(roundedRect: CGRect(x: -9, y: -2.8, width: 18, height: 5.4), cornerRadius: 1.2)
            gun.fill(receiver, with: .linearGradient(Gradient(colors: [gunLight, gunBody, gunDark]), startPoint: _tp(-9, -3), endPoint: _tp(9, 3)))
            gun.stroke(receiver, with: .color(outline), lineWidth: lw * 0.8)
            gun.fill(Path(roundedRect: CGRect(x: 1.5, y: -1.9, width: 4.6, height: 1.6), cornerRadius: 0.5), with: .color(Color(hex: 0x0C0D0B)))
            gun.fill(Path(roundedRect: CGRect(x: -8.5, y: -3.0, width: 17, height: 0.8), cornerRadius: 0.4), with: .color(gunEdge.opacity(0.7)))

            // Grip & trigger guard
            var grip = Path()
            grip.move(to: _tp(-1.8, 2.4))
            grip.addLine(to: _tp(2.2, 2.4))
            grip.addLine(to: _tp(0.2, 7.8))
            grip.addLine(to: _tp(-4.2, 7.2))
            grip.closeSubpath()
            gun.fill(grip, with: .color(gunDark))
            gun.stroke(grip, with: .color(outline), lineWidth: lw * 0.8)
            var tg = Path()
            tg.move(to: _tp(-1.2, 3.2))
            tg.addQuadCurve(to: _tp(2.2, 4.4), control: _tp(0.6, 5.4))
            gun.stroke(tg, with: .color(gunBody), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))

            // Magazine
            var mag = Path()
            mag.move(to: _tp(2.4, 2.2))
            mag.addQuadCurve(to: _tp(5.2, 11.5), control: _tp(5.2, 6.0))
            mag.addLine(to: _tp(8.6, 11.0))
            mag.addQuadCurve(to: _tp(6.4, 2.2), control: _tp(8.2, 6.0))
            mag.closeSubpath()
            gun.fill(mag, with: .linearGradient(Gradient(colors: [Color(hex: 0x3B3325), Color(hex: 0x241F16)]), startPoint: _tp(2, 3), endPoint: _tp(8, 11)))
            gun.stroke(mag, with: .color(outline), lineWidth: lw * 0.8)

            // Handguard
            let hg = Path(roundedRect: CGRect(x: 9, y: -2.5, width: 13.5, height: 5.0), cornerRadius: 1.5)
            gun.fill(hg, with: .linearGradient(Gradient(colors: [gunBody, Color(hex: 0x1B1D19)]), startPoint: _tp(9, -3), endPoint: _tp(22, 3)))
            gun.stroke(hg, with: .color(outline), lineWidth: lw * 0.8)
            for i in 0..<6 {
                let x = 10.5 + CGFloat(i) * 2.0
                gun.fill(Path(CGRect(x: x, y: -2.5, width: 0.9, height: 1.0)), with: .color(gunEdge.opacity(0.55)))
                gun.fill(Path(ellipseIn: CGRect(x: x + 0.2, y: 0.1, width: 1.2, height: 1.2)), with: .color(gunDark.opacity(0.85)))
            }

            // Optic
            gun.fill(Path(roundedRect: CGRect(x: -2.8, y: -4.6, width: 7.4, height: 2.0), cornerRadius: 0.7), with: .color(gunBody))
            let opt = Path(roundedRect: CGRect(x: -4.0, y: -8.2, width: 10, height: 4.2), cornerRadius: 1.2)
            gun.fill(opt, with: .color(gunDark))
            gun.stroke(opt, with: .color(outline), lineWidth: lw * 0.7)
            gun.fill(Path(roundedRect: CGRect(x: -2.6, y: -7.5, width: 7.2, height: 2.6), cornerRadius: 0.8), with: .color(Color(hex: 0x243B3B)))
            gun.fill(Path(ellipseIn: CGRect(x: -0.2, y: -6.7, width: 1.6, height: 1.6)), with: .color(Color(hex: 0xFF5A4A)))

            // Barrel, gas block, front sight, muzzle brake
            gun.fill(Path(roundedRect: CGRect(x: 22, y: -1.0, width: 10.8, height: 1.7), cornerRadius: 0.8), with: .color(gunLight))
            gun.fill(Path(roundedRect: CGRect(x: 23.5, y: -1.9, width: 2.4, height: 3.2), cornerRadius: 0.6), with: .color(gunDark))
            gun.fill(Path(roundedRect: CGRect(x: 28.2, y: -3.6, width: 1.4, height: 2.6), cornerRadius: 0.4), with: .color(gunDark))
            let brake = Path(roundedRect: CGRect(x: 32.2, y: -1.7, width: 3.0, height: 3.0), cornerRadius: 0.8)
            gun.fill(brake, with: .color(gunDark))
            gun.stroke(brake, with: .color(outline.opacity(0.6)), lineWidth: lw * 0.6)

            // Trigger hand & support hand on the rifle
            let gripHand = Path(ellipseIn: CGRect(x: -5.4, y: 1.0, width: 8.0, height: 7.8))
            gun.fill(gripHand, with: .color(glove))
            gun.stroke(gripHand, with: .color(outline), lineWidth: lw * 0.8)
            for i in 0..<3 {
                gun.fill(Path(roundedRect: CGRect(x: -4.4 + CGFloat(i) * 0.2, y: 2.2 + CGFloat(i) * 1.1, width: 6.2, height: 1.5), cornerRadius: 0.75), with: .color(Color(hex: 0x343A2E)))
            }
            let supportHand = Path(ellipseIn: CGRect(x: 10.4, y: -4.4, width: 7.6, height: 6.2))
            gun.fill(supportHand, with: .color(glove))
            gun.stroke(supportHand, with: .color(outline), lineWidth: lw * 0.8)
            for i in 0..<3 {
                gun.fill(Path(roundedRect: CGRect(x: 11.2 + CGFloat(i) * 1.7, y: -1.8, width: 1.5, height: 4.2), cornerRadius: 0.7), with: .color(Color(hex: 0x343A2E)))
            }

            // Muzzle flash & smoke
            if firing {
                let muzzle = _tp(36.2, 0)
                let flicker = CGFloat(sin(time * 75.0))
                gun.fill(
                    Path(ellipseIn: CGRect(x: muzzle.x - 14, y: muzzle.y - 14, width: 28, height: 28)),
                    with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE2A4).opacity(0.9), Color(hex: 0xFFB347).opacity(0.28), .clear]), center: muzzle, startRadius: 0, endRadius: 14)
                )
                SceneArt.muzzleFlashStar(in: &gun, at: muzzle, radius: 12 + flicker * 2.6, color: Color(hex: 0xFFCB63))
                SceneArt.muzzleFlashStar(in: &gun, at: muzzle, radius: 6.2 + flicker, color: Color(hex: 0xFFF5DA))
            }
            if rec > 0.05 && rec < 0.98 {
                let age = CGFloat(1 - rec)
                for i in 0..<3 {
                    let r = 2.4 + age * 5.6 + CGFloat(i) * 0.9
                    let sx = 36.6 + age * 3.6 + CGFloat(i) * 1.0
                    let sy = 0.4 + age * 5.2 + CGFloat(i) * 2.6
                    gun.fill(Path(ellipseIn: CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2)), with: .color(Color(hex: 0xD8D4C8).opacity(Double(0.22 * (1 - age)))))
                }
            }
        }

        // Ejected shell casing (flies up-right after a shot)
        if rec > 0.04 && rec < 0.99 {
            let age = CGFloat(1 - rec)
            let sx = 17.0 + age * 16.0
            let sy = -71.0 - age * 9.0 + age * age * 21.0
            ctx.drawLayer { sh in
                sh.translateBy(x: sx, y: sy)
                sh.rotate(by: .degrees(Double(age * 420)))
                let casePath = Path(roundedRect: CGRect(x: -1.5, y: -0.8, width: 3.0, height: 1.6), cornerRadius: 0.8)
                sh.fill(casePath, with: .color(Color(hex: 0xE6B85C).opacity(Double(1 - age * 0.5))))
                sh.stroke(casePath, with: .color(Color(hex: 0x7A5A22).opacity(0.7)), lineWidth: 0.35)
            }
        }
        _ = tc
    }
}
