import SwiftUI
import UIKit

struct RecoilView: View {
    @State private var categoryFilter = "الكل"
    @State private var selectedWeaponID = "m416"
    @State private var pattern: [CGPoint] = []
    @State private var offsetX: Double = 0
    @State private var offsetY: Double = 0
    @State private var shots: [CGPoint] = []
    @State private var hits = 0
    @State private var shotIndex = 0
    @State private var isFiring = false
    @State private var pressActive = false
    @State private var fireTimer: Timer?
    @State private var lastDrag: CGSize = .zero
    @State private var shotFlash = false
    @State private var shotTrail: [CGPoint] = []

    private let halfYaw = 38.0
    private let halfPitch = 30.0
    private let hitRadius = 2.2

    private var filteredWeapons: [Weapon] {
        WeaponLibrary.weapons(in: categoryFilter)
    }

    private var weapon: Weapon {
        WeaponLibrary.all.first { $0.id == selectedWeaponID } ?? WeaponLibrary.all[0]
    }

    private var accuracyText: String {
        guard shotIndex > 0 else { return "—" }
        return "\(Int((Double(hits) / Double(shotIndex) * 100).rounded()))%"
    }

    private var categoryTitle: String {
        switch categoryFilter {
        case "AR": return "بندقيات هجومية"
        case "SMG": return "رشاشات"
        case "LMG": return "رشاشات ثقيلة"
        case "DMR": return "قناصات أوتو"
        case "SR": return "قناصات"
        case "SG": return "شوزن"
        default: return "كل الأسلحة"
        }
    }

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(spacing: 14) {
                    header
                    weaponPicker
                    weaponStatsCard
                    patternCard
                    trainerCard
                    tipsCard
                    sourceNote
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .scrollIndicators(.hidden)
        }
        .onAppear {
            if pattern.isEmpty {
                setupWeapon()
            }
        }
        .onDisappear {
            stopFiring()
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(LinearGradient(colors: [Palette.red, Palette.redDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: "flame.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(Palette.bone)
            }
            .frame(width: 50, height: 50)
            .shadow(color: Palette.red.opacity(0.45), radius: 12, y: 5)
            VStack(alignment: .leading, spacing: 2) {
                Text("ساحة تدريب الارتداد")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.bone)
                Text("نمط رش \(WeaponLibrary.all.count) سلاح + تدريب مباشر زي رينج ببجي")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Palette.muted)
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 4)
    }

    // MARK: - Weapon picker

    private var weaponPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    categoryChip("الكل")
                    ForEach(WeaponLibrary.categories, id: \.self) { category in
                        categoryChip(category)
                    }
                }
                .padding(.vertical, 2)
            }
            .environment(\.layoutDirection, .leftToRight)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(filteredWeapons) { item in
                        weaponChip(item)
                    }
                }
                .padding(.vertical, 2)
            }
            .environment(\.layoutDirection, .leftToRight)

            Text("\(categoryTitle) — \(filteredWeapons.count) سلاح")
                .font(.system(size: 11.5, weight: .bold))
                .foregroundColor(Palette.muted)
        }
    }

    private func categoryChip(_ category: String) -> some View {
        let active = categoryFilter == category
        return Button {
            categoryFilter = category
            let list = WeaponLibrary.weapons(in: category)
            if !list.contains(where: { $0.id == selectedWeaponID }), let first = list.first {
                selectedWeaponID = first.id
                setupWeapon()
            }
        } label: {
            Text(category == "الكل" ? "الكل" : category)
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .foregroundColor(active ? Palette.ink : Palette.bone)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(active ? Palette.bone : Palette.soft, in: Capsule())
                .overlay(Capsule().stroke(active ? .clear : Palette.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func weaponChip(_ item: Weapon) -> some View {
        let selected = item.id == selectedWeaponID
        return Button {
            selectedWeaponID = item.id
            setupWeapon()
        } label: {
            VStack(spacing: 2) {
                Text(item.name)
                    .font(.system(size: 13.5, weight: .heavy, design: .rounded))
                    .foregroundColor(selected ? Palette.bone : Palette.bone.opacity(0.85))
                    .lineLimit(1)
                Text("\(item.category) • \(item.ammo)")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(selected ? Palette.bone.opacity(0.8) : Palette.muted)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .background(selected ? AnyShapeStyle(LinearGradient(colors: [Palette.red, Palette.redDeep], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(Palette.soft), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(selected ? Palette.bone.opacity(0.35) : Palette.line, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Stats

    private var weaponStatsCard: some View {
        Card(padding: 16, border: Palette.red.opacity(0.3)) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text(weapon.name)
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.bone)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Tag(text: "\(weapon.category) • \(weapon.ammo)", color: Palette.red)
                    Spacer(minLength: 0)
                    Text("\(weapon.rpm) RPM")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.gold)
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    statTile(value: String(format: "%.2f°", weapon.vertical), title: "صعود/طلقة")
                    statTile(value: String(format: "%.2f°", weapon.horizontal), title: "هزة جانبية")
                    statTile(value: String(format: "%.1f°/ث", weapon.recoilPerSecond), title: "سرعة الصعود")
                    statTile(value: "\(weapon.magazine)", title: "المخزن")
                    statTile(value: String(format: "%.1f ث", weapon.interval * Double(weapon.magazine)), title: "تفريغ المخزن")
                    statTile(value: String(format: "%.0f ms", weapon.interval * 1000), title: "بين الطلقات")
                }
                Text(weapon.note)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(Palette.bone.opacity(0.85))
                Text("الأرقام تقريبية للتدريب: رش واقف من غير إضافات. الارتداد الحقيقي ممكن يقل مع الـcompensator/الـgrip ووضعية القرفصاء.")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func statTile(value: String, title: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundColor(Palette.bone)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(title)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundColor(Palette.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Palette.soft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Pattern chart

    private var patternCard: some View {
        Card(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(title: "نمط الارتداد — \(weapon.name)", subtitle: "كل نقطة طلقة: الصعود لفوق (+) والهزة يمين/شمال (+). جرّب تعوّضه في الساحة تحت.", icon: "chart.xyaxis.line")
                GeometryReader { geo in
                    Canvas { context, size in
                        drawPattern(in: &context, size: size)
                    }
                }
                .frame(height: 230)
                .background(Color.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.line, lineWidth: 1))
                .environment(\.layoutDirection, .leftToRight)
                HStack(spacing: 12) {
                    legendDot(color: Palette.red, text: "بداية الرش")
                    legendDot(color: Palette.gold, text: "آخر الرش")
                    Spacer()
                    Text("الخط = مسار الرش")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Palette.muted)
                }
            }
        }
    }

    private func legendDot(color: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Palette.muted)
        }
    }

    private func drawPattern(in context: inout GraphicsContext, size: CGSize) {
        let points = pattern.isEmpty ? weapon.pattern() : pattern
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
            CGPoint(
                x: size.width / 2 + point.x * scaleX,
                y: size.height - padY - point.y * scaleY
            )
        }

        var line = Path()
        let mapped = points.map(map)
        if let first = mapped.first {
            line.move(to: first)
            for p in mapped.dropFirst() {
                line.addLine(to: p)
            }
        }
        context.stroke(line, with: .color(Palette.bone.opacity(0.5)), style: StrokeStyle(lineWidth: 2, lineJoin: .round))

        for (index, point) in mapped.enumerated() {
            let t = points.count > 1 ? Double(index) / Double(points.count - 1) : 0
            let color = Color(hex: 0xC3182A).blended(with: Palette.gold, fraction: t)
            let radius: CGFloat = index == 0 ? 6 : (index == points.count - 1 ? 5 : 3.6)
            let dot = Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
            context.fill(dot, with: .color(color))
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

    // MARK: - Trainer

    private var trainerCard: some View {
        Card(padding: 16, border: Palette.red.opacity(0.35)) {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "تدرّب على رش \(weapon.name) في الساحة", subtitle: "اسحب في الساحة عشان تعوّض الارتداد، ودوس مطوّل على «اضرب» لتفريغ المخزن. خلي المؤشر على الهدف.", icon: "hand.draw.fill")

                ZStack {
                    GeometryReader { geo in
                        Canvas { context, size in
                            drawRange(in: &context, size: size)
                        }
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    let dx = value.translation.width - lastDrag.width
                                    let dy = value.translation.height - lastDrag.height
                                    lastDrag = value.translation
                                    let kx = halfYaw / Double(max(geo.size.width / 2, 1)) * 0.9
                                    let ky = halfPitch / Double(max(geo.size.height / 2, 1)) * 0.9
                                    offsetX = max(-32, min(32, offsetX + Double(dx) * kx))
                                    offsetY = max(-28, min(28, offsetY - Double(dy) * ky))
                                }
                                .onEnded { _ in
                                    lastDrag = .zero
                                }
                        )
                    }
                    .environment(\.layoutDirection, .leftToRight)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.line, lineWidth: 1))

                    VStack {
                        HStack(spacing: 8) {
                            Text("\(weapon.name) • \(shotIndex)/\(weapon.magazine)")
                                .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                                .foregroundColor(Palette.bone)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Palette.ink.opacity(0.72), in: Capsule())
                            Spacer()
                            Text("الإصابة \(accuracyText)")
                                .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                                .foregroundColor(hits > 0 ? Palette.green : Palette.bone)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Palette.ink.opacity(0.72), in: Capsule())
                        }
                        Spacer()
                        HStack {
                            Text("50m • RANGE")
                                .font(.system(size: 10, weight: .heavy, design: .rounded))
                                .foregroundColor(Palette.bone.opacity(0.6))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Palette.ink.opacity(0.45), in: Capsule())
                            Spacer()
                        }
                    }
                    .padding(10)
                    .environment(\.layoutDirection, .leftToRight)
                }
                .frame(height: 340)
                .environment(\.layoutDirection, .rightToLeft)

                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(LinearGradient(colors: [Palette.red, Palette.redDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 80, height: 80)
                            .shadow(color: Palette.red.opacity(pressActive ? 0.7 : 0.35), radius: pressActive ? 18 : 10, y: 4)
                        Circle()
                            .stroke(Palette.bone.opacity(0.9), lineWidth: 3)
                            .frame(width: 80, height: 80)
                        VStack(spacing: 1) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 17, weight: .bold))
                            Text("اضرب")
                                .font(.system(size: 14, weight: .heavy, design: .rounded))
                        }
                        .foregroundColor(Palette.bone)
                    }
                    .scaleEffect(shotFlash ? 0.94 : 1.0)
                    .animation(.easeOut(duration: 0.08), value: shotFlash)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in
                                if !pressActive {
                                    pressActive = true
                                    beginFiring()
                                }
                            }
                            .onEnded { _ in
                                pressActive = false
                                stopFiring()
                            }
                    )
                    .environment(\.layoutDirection, .leftToRight)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("دوس مطوّل = رش تلقائي (\(weapon.rpm) RPM)")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.bone)
                        Text("وانت بتضرب، اسحب لتحت/عكس الارتداد في الساحة فوق. الهدف: تخلي المؤشر جوّه الهدف لأكبر عدد طلقات.")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(Palette.muted)
                            .fixedSize(horizontal: false, vertical: true)
                        Button {
                            resetTrainer()
                        } label: {
                            Label("إعادة التدريب", systemImage: "arrow.counterclockwise")
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundColor(Palette.red)
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer(minLength: 0)
                }
                .environment(\.layoutDirection, .rightToLeft)
            }
        }
    }

    private func drawRange(in context: inout GraphicsContext, size: CGSize) {
        let horizonY = size.height * 0.40
        // Sky
        context.fill(
            Path(CGRect(x: 0, y: 0, width: size.width, height: horizonY + 2)),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0x1B2A3A), Color(hex: 0x3E5468), Color(hex: 0x8A7A66)]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: horizonY)
            )
        )
        let sunCenter = CGPoint(x: size.width * 0.7, y: horizonY - 36)
        let sun = Path(ellipseIn: CGRect(x: sunCenter.x - 85, y: sunCenter.y - 85, width: 170, height: 170))
        context.fill(sun, with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE0A8).opacity(0.55), .clear]), center: sunCenter, startRadius: 0, endRadius: 100))
        // Hills
        var hills = Path()
        hills.move(to: CGPoint(x: 0, y: horizonY))
        hills.addCurve(to: CGPoint(x: size.width * 0.32, y: horizonY - 40), control1: CGPoint(x: size.width * 0.1, y: horizonY - 14), control2: CGPoint(x: size.width * 0.2, y: horizonY - 44))
        hills.addCurve(to: CGPoint(x: size.width * 0.64, y: horizonY - 14), control1: CGPoint(x: size.width * 0.44, y: horizonY - 34), control2: CGPoint(x: size.width * 0.52, y: horizonY - 8))
        hills.addCurve(to: CGPoint(x: size.width, y: horizonY - 46), control1: CGPoint(x: size.width * 0.8, y: horizonY - 22), control2: CGPoint(x: size.width * 0.9, y: horizonY - 52))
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
        // Lanes
        var lanes = Path()
        for i in -4...4 where i != 0 {
            let fraction = CGFloat(i) / 4.0
            lanes.move(to: CGPoint(x: size.width / 2 + fraction * size.width * 0.08, y: horizonY))
            lanes.addLine(to: CGPoint(x: size.width / 2 + fraction * size.width * 0.75, y: size.height))
        }
        context.stroke(lanes, with: .color(Palette.bone.opacity(0.07)), lineWidth: 1)

        // Props
        drawCrate(in: &context, rect: CGRect(x: 10, y: size.height - 96, width: 56, height: 50), color: Color(hex: 0x4E4A33))
        drawCrate(in: &context, rect: CGRect(x: size.width - 74, y: size.height - 86, width: 62, height: 48), color: Color(hex: 0x4A4631))
        drawBarrel(in: &context, center: CGPoint(x: 82, y: size.height - 44), scale: 0.8)
        drawBarrel(in: &context, center: CGPoint(x: size.width - 104, y: size.height - 38), scale: 0.75)

        let center = mapPoint(0, 0, size: size)
        let rx = CGFloat(hitRadius / halfYaw) * size.width / 2
        let ry = CGFloat(hitRadius / halfPitch) * size.height / 2
        let scale = min(size.width / 360.0, 1.3)
        drawCharacter(in: &context, center: center, rx: rx, ry: ry, scale: scale)

        // Bullet holes
        let mappedShots: [CGPoint] = shots.map { mapPoint(Double($0.x), Double($0.y), size: size) }
        if mappedShots.count > 1 {
            var trail = Path()
            trail.move(to: mappedShots[0])
            for p in mappedShots.dropFirst() { trail.addLine(to: p) }
            context.stroke(trail, with: .color(Palette.gold.opacity(0.5)), style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))
        }
        for (index, point) in mappedShots.enumerated() {
            let source = shots[index]
            let hit = hypot(Double(source.x), Double(source.y)) <= hitRadius
            let radius: CGFloat = hit ? 4.2 : 3.0
            let dot = Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
            context.fill(dot, with: .color(hit ? Palette.red : Palette.bone.opacity(0.45)))
            if hit {
                let ring = Path(ellipseIn: CGRect(x: point.x - 7, y: point.y - 7, width: 14, height: 14))
                context.stroke(ring, with: .color(Palette.red.opacity(0.7)), lineWidth: 1.5)
            }
        }

        // Crosshair at current aim offset
        let aimPoint = mapPoint(offsetX, offsetY, size: size)
        let gap = 7 * scale
        let length = 16 * scale
        var lines = Path()
        lines.move(to: CGPoint(x: aimPoint.x - gap - length, y: aimPoint.y))
        lines.addLine(to: CGPoint(x: aimPoint.x - gap, y: aimPoint.y))
        lines.move(to: CGPoint(x: aimPoint.x + gap, y: aimPoint.y))
        lines.addLine(to: CGPoint(x: aimPoint.x + gap + length, y: aimPoint.y))
        lines.move(to: CGPoint(x: aimPoint.x, y: aimPoint.y - gap - length))
        lines.addLine(to: CGPoint(x: aimPoint.x, y: aimPoint.y - gap))
        lines.move(to: CGPoint(x: aimPoint.x, y: aimPoint.y + gap))
        lines.addLine(to: CGPoint(x: aimPoint.x, y: aimPoint.y + gap + length))
        context.stroke(lines, with: .color(Palette.bone), style: StrokeStyle(lineWidth: 2.6 * scale, lineCap: .round))
        let dot = Path(ellipseIn: CGRect(x: aimPoint.x - 2.4, y: aimPoint.y - 2.4, width: 4.8, height: 4.8))
        context.fill(dot, with: .color(Palette.gold))

        // Vignette
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: [.clear, Color.black.opacity(0.3)]),
                startPoint: CGPoint(x: 0, y: size.height * 0.6),
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
    }

    private func mapPoint(_ x: Double, _ y: Double, size: CGSize) -> CGPoint {
        CGPoint(
            x: size.width / 2 + CGFloat(x / halfYaw) * size.width / 2,
            y: size.height / 2 - CGFloat(y / halfPitch) * size.height / 2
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
        let w: CGFloat = 38 * scale
        let h: CGFloat = 56 * scale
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

    private func drawCharacter(in context: inout GraphicsContext, center: CGPoint, rx: CGFloat, ry: CGFloat, scale: CGFloat) {
        let cx = center.x
        let cy = center.y
        let shadow = Path(ellipseIn: CGRect(x: cx - rx * 1.5, y: cy + ry * 2.5, width: rx * 3.0, height: ry * 0.55))
        context.fill(shadow, with: .color(.black.opacity(0.4)))

        let jacket = Color(hex: 0x4F5C3C)
        let jacketDark = Color(hex: 0x3A442B)
        let pants = Color(hex: 0x525A44)
        let vest = Color(hex: 0x2F3524)
        let skin = Color(hex: 0xB88C6A)
        let boots = Color(hex: 0x1E1F1C)

        // Legs (fit inside the trainer area above the bottom HUD)
        let legTop = cy + ry * 0.95
        let legBottom = cy + ry * 2.55
        let legW = rx * 0.62
        for leg in [
            CGRect(x: cx - rx * 0.70, y: legTop, width: legW, height: legBottom - legTop),
            CGRect(x: cx + rx * 0.08, y: legTop, width: legW, height: legBottom - legTop),
        ] {
            let path = Path(roundedRect: leg, cornerRadius: legW * 0.35)
            context.fill(path, with: .color(pants))
            context.stroke(path, with: .color(.black.opacity(0.35)), lineWidth: 1.5)
        }
        for bx in [cx - rx * 0.80, cx + rx * 0.00] {
            let boot = Path(roundedRect: CGRect(x: bx, y: legBottom - ry * 0.18, width: legW * 1.1, height: ry * 0.5), cornerRadius: rx * 0.14)
            context.fill(boot, with: .color(boots))
        }
        // Arms
        let shoulderY = cy - ry * 0.9
        let armW = rx * 0.40
        for arm in [
            CGRect(x: cx - rx * 1.34, y: shoulderY, width: armW, height: ry * 1.95),
            CGRect(x: cx + rx * 0.94, y: shoulderY, width: armW, height: ry * 1.95),
        ] {
            let path = Path(roundedRect: arm, cornerRadius: armW * 0.45)
            context.fill(path, with: .color(jacketDark))
            context.stroke(path, with: .color(.black.opacity(0.3)), lineWidth: 1.2)
        }
        // Torso
        let torsoRect = CGRect(x: cx - rx * 0.96, y: cy - ry * 1.0, width: rx * 1.92, height: ry * 2.1)
        let torso = Path(roundedRect: torsoRect, cornerRadius: rx * 0.42)
        context.fill(torso, with: .color(jacket))
        context.stroke(torso, with: .color(.black.opacity(0.35)), lineWidth: 1.5)
        // Vest
        let vestPath = Path(roundedRect: torsoRect.insetBy(dx: rx * 0.12, dy: ry * 0.1), cornerRadius: rx * 0.3)
        context.fill(vestPath, with: .color(vest))
        for px in [cx - rx * 0.48, cx + rx * 0.10] {
            let pouch = Path(roundedRect: CGRect(x: px, y: cy + ry * 0.2, width: rx * 0.38, height: ry * 0.42), cornerRadius: rx * 0.08)
            context.fill(pouch, with: .color(Color(hex: 0x1F2418)))
        }
        // Head & helmet
        let headR = rx * 0.44
        let headCenter = CGPoint(x: cx, y: cy - ry * 1.75)
        let neck = Path(roundedRect: CGRect(x: cx - rx * 0.16, y: cy - ry * 1.4, width: rx * 0.32, height: ry * 0.42), cornerRadius: rx * 0.1)
        context.fill(neck, with: .color(skin))
        let head = Path(ellipseIn: CGRect(x: headCenter.x - headR, y: headCenter.y - headR, width: headR * 2, height: headR * 2))
        context.fill(head, with: .color(skin))
        context.stroke(head, with: .color(.black.opacity(0.35)), lineWidth: 1.2)
        let helmet = Path(ellipseIn: CGRect(x: headCenter.x - headR * 1.08, y: headCenter.y - headR * 1.12, width: headR * 2.16, height: headR * 1.35))
        context.fill(helmet, with: .color(jacketDark))
        context.stroke(helmet, with: .color(.black.opacity(0.4)), lineWidth: 1.2)
        // Rifle across chest
        var rifle = Path()
        rifle.move(to: CGPoint(x: cx - rx * 1.15, y: cy + ry * 0.2))
        rifle.addLine(to: CGPoint(x: cx + rx * 1.05, y: cy - ry * 0.35))
        context.stroke(rifle, with: .color(Color(hex: 0x1A1B18)), style: StrokeStyle(lineWidth: rx * 0.16, lineCap: .round))

        // Distance tag
        context.draw(
            Text("50m")
                .font(.system(size: 10 * scale, weight: .heavy, design: .rounded))
                .foregroundColor(Palette.bone),
            at: CGPoint(x: cx, y: cy - ry * 2.75)
        )

        // Hit-zone dashed rings
        let outer = Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
        context.stroke(outer, with: .color(Palette.red.opacity(0.9)), style: StrokeStyle(lineWidth: 2.2, dash: [6, 4]))
        let inner = Path(ellipseIn: CGRect(x: cx - rx * 0.18, y: cy - ry * 0.18, width: rx * 0.36, height: ry * 0.36))
        context.fill(inner, with: .color(Palette.red.opacity(0.85)))
    }

    private var tipsCard: some View {
        Card(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(title: "إزاي تتحكم في الارتداد؟", icon: "lightbulb.fill")
                tip("أول 3-5 طلقات صعودها أقل — ابدأ السحب لتحت بهدوء من أول طلقة.")
                tip("البيريل M762 وAKM أعلى بريكول وهزة — سحبة قصيرة متكررة أفضل من سحبة طويلة.")
                tip("M416 وSCAR-L وAUG وQBZ أهدى — محتاجين سحب أقل ومتابعة أدق.")
                tip("Vector وUZI وMP5K سرعتهم عالية جدًا — ركّز على تثبيت المؤشر مش على السحب الكتير.")
                tip("الـDMR والقناصات (Mini14/SKS/SLR/Kar98/AWM…) طلقة-طلقة: بريكول أعلى لكل طلقة فاستنى استقرار السلاح.")
                tip("S12K/S686/S1897/DBS بريكولها عالي جدًا لكل طلقة — استخدمها في القريب جدًا.")
                tip("M7 بندقية حديثة متوازنة: بريكول أقل من AKM/بيريل، وسحب متوسط لتحت يخليها ثابتة.")
                tip("في اللعبة الحقيقية: الـcompensator والـgrip ووضعية الجسم (واقف/قاعد/منبطح) بيقللوا الارتداد.")
            }
        }
    }

    private func tip(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle().fill(Palette.red).frame(width: 5, height: 5).padding(.top, 6)
            Text(text)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundColor(Palette.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var sourceNote: some View {
        Text("أرقام الارتداد تقديرية للتدريب ومبنية على مقاييس منشورة من لعب حقيقي في PUBG Mobile (وقوف بدون إضافات) ومقارنتها بجداول إحصائيات الأسلحة — مش أرقام رسمية من اللعبة.")
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(Palette.muted.opacity(0.85))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 6)
    }

    // MARK: - Logic

    private func setupWeapon() {
        stopFiring()
        pattern = weapon.pattern()
        resetTrainer()
    }

    private func resetTrainer() {
        stopFiring()
        offsetX = 0
        offsetY = 0
        shots = []
        hits = 0
        shotIndex = 0
        lastDrag = .zero
    }

    private func beginFiring() {
        guard !isFiring else { return }
        if shotIndex >= weapon.magazine {
            resetTrainer()
        }
        isFiring = true
        fireOne()
        guard shotIndex < weapon.magazine else {
            stopFiring()
            return
        }
        let timer = Timer(timeInterval: weapon.interval, repeats: true) { _ in
            fireOne()
        }
        fireTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func stopFiring() {
        fireTimer?.invalidate()
        fireTimer = nil
        isFiring = false
    }

    private func fireOne() {
        guard shotIndex < pattern.count, shotIndex < weapon.magazine else {
            stopFiring()
            return
        }
        let current = pattern[shotIndex]
        let previous = shotIndex > 0 ? pattern[shotIndex - 1] : .zero
        offsetY += Double(current.y - previous.y)
        offsetX += Double(current.x - previous.x)

        let hit = hypot(offsetX, offsetY) <= hitRadius
        shots.append(CGPoint(x: offsetX, y: offsetY))
        if hit { hits += 1 }
        shotIndex += 1
        shotFlash = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            shotFlash = false
        }
        let haptic = UIImpactFeedbackGenerator(style: .light)
        haptic.impactOccurred(intensity: 0.5)
        if shotIndex >= weapon.magazine {
            stopFiring()
            pressActive = false
        }
    }
}

private extension Color {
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
