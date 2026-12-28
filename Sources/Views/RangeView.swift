import CoreMotion
import SwiftUI
import UIKit

struct RangeView: View {
    @EnvironmentObject private var model: AppModel

    @State private var categoryFilter = "الكل"
    @State private var selectedWeaponID = "m416"
    @State private var pattern: [CGPoint] = []

    @State private var baseYaw: Double = 0
    @State private var basePitch: Double = 0
    @State private var recoilYaw: Double = 0
    @State private var recoilPitch: Double = 0

    @State private var shots: [CGPoint] = []
    @State private var shotHits: [Bool] = []
    @State private var hits = 0
    @State private var shotIndex = 0
    @State private var isFiring = false
    @State private var pressActive = false
    @State private var fireTimer: Timer?
    @State private var lastDrag: CGSize = .zero
    @State private var lastDragTime: Double = 0
    @State private var smoothedVelocity: Double = 0
    @State private var shotFlash = false
    @State private var muzzleFlash = 0.0
    @State private var showPattern = false
    @State private var showStats = true
    @StateObject private var gyro = GyroController()
    @State private var lastShotTime: Double = -10
    @State private var lastHitTime: Double = -10
    @State private var inputMove: Double = 0
    @State private var strafeInput: Double = 0
    @State private var lastInputTime: Double = -10
    @State private var bursts: [HitBurst] = []
    @State private var tracers: [Tracer] = []

    struct HitBurst: Identifiable {
        let id = UUID()
        let point: CGPoint
        let start: Double
        let seed: Double
        let isHead: Bool
        let dust: Bool
        let scale: CGFloat
    }

    struct Tracer: Identifiable {
        let id = UUID()
        let from: CGPoint
        let to: CGPoint
        let start: Double
        let scale: CGFloat
    }

    private let halfYaw = 45.0
    private let halfPitch = 26.0
    private let hitRadius = 2.4

    private var sceneSize: CGSize {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
        return scene?.keyWindow?.bounds.size ?? CGSize(width: 852, height: 393)
    }

    private var sceneScale: CGFloat {
        min(sceneSize.height / 390.0, 1.6)
    }

    private var settings: SensSettings { model.settings }

    private var filteredWeapons: [Weapon] {
        WeaponLibrary.weapons(in: categoryFilter)
    }

    private var weapon: Weapon {
        WeaponLibrary.all.first { $0.id == selectedWeaponID } ?? WeaponLibrary.all[0]
    }

    private var cameraYaw: Double { baseYaw + recoilYaw }
    private var cameraPitch: Double { basePitch + recoilPitch }

    private var accuracyText: String {
        guard shotIndex > 0 else { return "—" }
        return "\(Int((Double(hits) / Double(shotIndex) * 100).rounded()))%"
    }

    private var categoryTitle: String {
        switch categoryFilter {
        case "AR": return "بندقيات هجومية (AR)"
        case "SMG": return "رشاشات (SMG)"
        case "LMG": return "رشاشات ثقيلة (LMG)"
        case "DMR": return "قناصات أوتو (DMR)"
        case "SR": return "قناصات (SR)"
        case "SG": return "شوزن (SG)"
        default: return "كل الأسلحة"
        }
    }

    var body: some View {
        ZStack {
            GeometryReader { geo in
                ZStack {
                    scene(size: geo.size)
                    hud(size: geo.size)
                    if showPattern {
                        patternPanel
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .environment(\.layoutDirection, .leftToRight)
                .contentShape(Rectangle())
                .simultaneousGesture(lookGesture(size: geo.size))
            }
        }
        .ignoresSafeArea()
        .onAppear {
            if pattern.isEmpty { setupWeapon() }
            startGyroIfNeeded()
        }
        .onDisappear {
            stopFiring()
            stopGyro()
        }
    }

    // MARK: - Scene

    private func scene(size: CGSize) -> some View {
        TimelineView(.animation) { timeline in
            Canvas { context, canvasSize in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let sinceShot = t - lastShotTime
                let recoil = (sinceShot >= 0 && sinceShot < 1.2) ? exp(-sinceShot * 9.0) : 0
                let sinceHit = t - lastHitTime
                let flinch = (sinceHit >= 0 && sinceHit < 1.2) ? exp(-sinceHit * 6.5) : 0
                let firing = recoil > 0.16
                let inputAge = max(0, t - lastInputTime)
                let move = max(0, min(1, inputMove * exp(-inputAge * 5.0)))
                let strafe = strafeInput * exp(-inputAge * 3.0)
                let scale = min(canvasSize.height / 390.0, 1.6)

                SceneArt.drawWorld(
                    in: &context,
                    size: canvasSize,
                    cameraYaw: cameraYaw,
                    cameraPitch: cameraPitch,
                    halfYaw: halfYaw,
                    halfPitch: halfPitch,
                    time: t
                )
                // Target dummy at world (0,0) — 50m away.
                let targetPoint = SceneArt.screenPoint(
                    yaw: 0,
                    pitch: 0,
                    cameraYaw: cameraYaw,
                    cameraPitch: cameraPitch,
                    size: canvasSize,
                    halfYaw: halfYaw,
                    halfPitch: halfPitch
                )
                let enemyHeight = canvasSize.height * 0.37
                // Hit-zone ellipse from world degrees
                let rx = CGFloat(hitRadius / halfYaw) * canvasSize.width * 0.46
                let ry = CGFloat(hitRadius / halfPitch) * canvasSize.height * 0.30
                let ring = Path(ellipseIn: CGRect(x: targetPoint.x - rx, y: targetPoint.y - ry, width: rx * 2, height: ry * 2))
                context.stroke(ring, with: .color(Palette.red.opacity(0.85)), style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                let feet = CGPoint(x: targetPoint.x, y: targetPoint.y + enemyHeight * 0.55)
                SceneArt.drawEnemy(in: &context, at: feet, height: enemyHeight, hitRatio: 0, recoil: firing ? CGFloat(max(0.4, recoil * 0.6)) : 0, firing: false, hitFlash: CGFloat(flinch), time: t, flinch: CGFloat(flinch))

                // Bullet tracers & impact bursts
                for tracer in tracers {
                    let age = (t - tracer.start) / 0.24
                    SceneArt.drawTracer(in: &context, from: tracer.from, to: tracer.to, progress: age, scale: tracer.scale)
                }
                for burst in bursts {
                    let age = (t - burst.start) / 0.55
                    SceneArt.drawHitBurst(in: &context, at: burst.point, progress: age, scale: burst.scale, seed: burst.seed, isHead: burst.isHead, dust: burst.dust)
                }

                // Bullet impacts in world space (offset from the target).
                if shots.count > 1 {
                    var trail = Path()
                    for (index, shot) in shots.enumerated() {
                        let p = SceneArt.screenPoint(yaw: Double(shot.x), pitch: Double(shot.y), cameraYaw: cameraYaw, cameraPitch: cameraPitch, size: canvasSize, halfYaw: halfYaw, halfPitch: halfPitch)
                        if index == 0 { trail.move(to: p) } else { trail.addLine(to: p) }
                    }
                    context.stroke(trail, with: .color(Palette.gold.opacity(0.45)), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))
                }
                for (index, shot) in shots.enumerated() {
                    let p = SceneArt.screenPoint(yaw: Double(shot.x), pitch: Double(shot.y), cameraYaw: cameraYaw, cameraPitch: cameraPitch, size: canvasSize, halfYaw: halfYaw, halfPitch: halfPitch)
                    let hit = index < shotHits.count && shotHits[index]
                    let radius: CGFloat = hit ? 5 : 3.2
                    context.fill(Path(ellipseIn: CGRect(x: p.x - radius, y: p.y - radius, width: radius * 2, height: radius * 2)), with: .color(hit ? Palette.red : Palette.bone.opacity(0.55)))
                    if hit {
                        context.stroke(Path(ellipseIn: CGRect(x: p.x - 9, y: p.y - 9, width: 18, height: 18)), with: .color(Palette.red.opacity(0.65)), lineWidth: 1.6)
                    }
                }

                let anim = PlayerAnimation(
                    time: t,
                    lookYaw: cameraYaw / halfYaw,
                    lookPitch: cameraPitch / halfPitch,
                    move: move,
                    strafe: strafe,
                    recoil: recoil,
                    firing: firing
                )
                SceneArt.drawPlayer(in: &context, size: canvasSize, mode: settings.cameraMode, anim: anim)
                SceneArt.drawCrosshair(in: &context, at: CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2), scale: scale * 1.05, spread: 1.0 + CGFloat(recoil * 1.1))
                context.fill(
                    Path(CGRect(origin: .zero, size: canvasSize)),
                    with: .radialGradient(
                        Gradient(colors: [.clear, .clear, Color.black.opacity(0.32)]),
                        center: CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2),
                        startRadius: 0,
                        endRadius: max(canvasSize.width, canvasSize.height) * 0.72
                    )
                )
            }
            .frame(width: size.width, height: size.height)
        }
    }

    // MARK: - Input

    private func lookGesture(size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let dx = Double(value.translation.width - lastDrag.width)
                let dy = Double(value.translation.height - lastDrag.height)
                lastDrag = value.translation
                let now = Date().timeIntervalSinceReferenceDate
                let dt = max(now - lastDragTime, 0.001)
                lastDragTime = now
                let rawVelocity = abs(dx) / dt
                smoothedVelocity = smoothedVelocity * 0.6 + rawVelocity * 0.4
                var accel = 1.0
                if settings.horizontalSwipeAcceleration {
                    accel = 1.0 + min(0.6, smoothedVelocity / 1800.0)
                }
                // Training range uses a fixed 1.0x camera mapping so you can feel
                // the weapon recoil itself (independent from your calibrated numbers).
                baseYaw = min(halfYaw, max(-halfYaw, baseYaw + dx / Double(max(size.width, 1)) * 80.0 * accel))
                basePitch = min(halfPitch, max(-halfPitch, basePitch - dy / Double(max(size.height, 1)) * 55.0))
                inputMove = max(inputMove * 0.45, min(1, (abs(dx) + abs(dy)) / dt / 900.0))
                strafeInput = max(-1, min(1, strafeInput * 0.5 + (dx / dt) / 900.0 * 0.5))
                lastInputTime = now
            }
            .onEnded { _ in
                lastDrag = .zero
                smoothedVelocity = 0
            }
    }

    private var homeButtonOnLeft: Bool {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
        return scene?.interfaceOrientation == .landscapeLeft
    }

    private func startGyroIfNeeded() {
        guard settings.gyroEnabled, gyro.isAvailable else {
            gyro.stop()
            return
        }
        gyro.onRotation = { rateX, rateY, gravityX, gravityY, dt in
            let factor = model.settings.gyroFactorForTest() * 0.8
            guard factor > 0 else { return }
            let delta = GyroMapper.delta(
                rateX: rateX,
                rateY: rateY,
                gravityX: gravityX,
                gravityY: gravityY,
                fallbackHomeButtonOnLeft: homeButtonOnLeft,
                factor: factor,
                dt: dt,
                invertYaw: model.settings.gyroInvertYaw,
                invertPitch: model.settings.gyroInvertPitch
            )
            baseYaw = min(halfYaw, max(-halfYaw, baseYaw + delta.yawDeg))
            basePitch = min(halfPitch, max(-halfPitch, basePitch + delta.pitchDeg))
            let now = Date.timeIntervalSinceReferenceDate
            inputMove = max(inputMove * 0.55, min(1, (abs(delta.yawDeg) + abs(delta.pitchDeg)) / 2.6))
            strafeInput = max(-1, min(1, strafeInput * 0.6 + delta.yawDeg / 2.6 * 0.4))
            lastInputTime = now
        }
        gyro.start()
    }

    private func stopGyro() {
        gyro.onRotation = nil
        gyro.stop()
    }

    // MARK: - HUD

    private func hud(size: CGSize) -> some View {
        ZStack {
            // Top bar
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Button {
                        stopFiring()
                        stopGyro()
                        model.screen = .home
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundColor(Palette.bone)
                            .frame(width: 38, height: 38)
                            .background(Palette.ink.opacity(0.68), in: Circle())
                    }
                    .buttonStyle(.plain)

                    Menu {
                        Button("كل الأسلحة") { selectCategory("الكل") }
                        ForEach(WeaponLibrary.categories, id: \.self) { category in
                            Button(categoryTitleFor(category)) { selectCategory(category) }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "square.grid.2x2.fill").font(.system(size: 10, weight: .bold))
                            Text(categoryFilter == "الكل" ? "الكل" : categoryFilter)
                                .font(.system(size: 12, weight: .heavy, design: .rounded))
                            Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold))
                        }
                        .foregroundColor(Palette.bone)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Palette.ink.opacity(0.68), in: Capsule())
                    }

                    Menu {
                        ForEach(filteredWeapons) { item in
                            Button {
                                selectedWeaponID = item.id
                                Haptics.selection()
                                setupWeapon()
                            } label: {
                                Text("\(item.name)  •  \(item.rpm) RPM  •  \(item.magazine) طلقة")
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "scope").font(.system(size: 10, weight: .bold))
                            Text(weapon.name)
                                .font(.system(size: 13, weight: .heavy, design: .rounded))
                            Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold))
                        }
                        .foregroundColor(Palette.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Palette.bone, in: Capsule())
                    }

                    Button {
                        withAnimation(.easeOut(duration: 0.15)) { showPattern.toggle() }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "chart.xyaxis.line").font(.system(size: 10, weight: .bold))
                            Text("نمط الارتداد").font(.system(size: 12, weight: .heavy, design: .rounded))
                        }
                        .foregroundColor(Palette.gold)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Palette.ink.opacity(0.68), in: Capsule())
                        .overlay(Capsule().stroke(Palette.gold.opacity(0.35), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 0)

                    if showStats {
                        HStack(spacing: 8) {
                            statChip("RPM", "\(weapon.rpm)")
                            statChip("صعود/طلقة", String(format: "%.2f°", weapon.vertical))
                            statChip("هزة", String(format: "%.2f°", weapon.horizontal))
                            statChip("المخزن", "\(weapon.magazine)")
                        }
                    }

                    Button {
                        Haptics.selection()
                        resetTrainer()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.counterclockwise").font(.system(size: 10, weight: .bold))
                            Text("إعادة").font(.system(size: 12, weight: .heavy, design: .rounded))
                        }
                        .foregroundColor(Palette.bone)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Palette.ink.opacity(0.68), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 22)
                .padding(.top, 8)
                .safeAreaPadding(.top, 6)
                .environment(\.layoutDirection, .rightToLeft)

                Spacer()
            }

            // Bottom row: info + fire button
            VStack {
                Spacer()
                HStack(alignment: .bottom, spacing: 10) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            miniChip(icon: "flame.fill", text: "\(shotIndex)/\(weapon.magazine) طلقة", tint: Palette.red)
                            miniChip(icon: "target", text: "الإصابة \(accuracyText)", tint: hits > 0 ? Palette.green : Palette.bone)
                            miniChip(icon: "gyroscope", text: settings.gyroEnabled ? "Gyro ON" : "Gyro OFF", tint: settings.gyroEnabled ? Palette.green : Palette.muted)
                            miniChip(icon: "camera.fill", text: settings.cameraMode == "fpp" ? "FPP" : "TPP", tint: Palette.blue)
                        }
                        Text("اسحب لتعويض الارتداد • اضغط مطوّل على «اضرب» لتفريغ المخزن")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Palette.bone.opacity(0.78))
                        Text(weapon.note)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundColor(Palette.muted)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Palette.ink.opacity(0.6), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .environment(\.layoutDirection, .rightToLeft)

                    Spacer(minLength: 0)

                    ZStack {
                        Circle()
                            .fill(LinearGradient(colors: [Palette.red, Palette.redDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 90, height: 90)
                            .shadow(color: Palette.red.opacity(pressActive ? 0.75 : 0.4), radius: pressActive ? 20 : 11, y: 5)
                        Circle().stroke(Palette.bone.opacity(0.9), lineWidth: 3).frame(width: 90, height: 90)
                        VStack(spacing: 1) {
                            Image(systemName: "flame.fill").font(.system(size: 18, weight: .bold))
                            Text("اضرب").font(.system(size: 15, weight: .heavy, design: .rounded))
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
                                    Haptics.medium()
                                    beginFiring()
                                }
                            }
                            .onEnded { _ in
                                pressActive = false
                                stopFiring()
                            }
                    )
                    .environment(\.layoutDirection, .leftToRight)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
                .safeAreaPadding(.bottom, 6)
            }
        }
    }

    private func statChip(_ title: String, _ value: String) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                .foregroundColor(Palette.bone)
                .environment(\.layoutDirection, .leftToRight)
            Text(title)
                .font(.system(size: 8.5, weight: .bold))
                .foregroundColor(Palette.muted)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(Palette.ink.opacity(0.62), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private func miniChip(icon: String, text: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 9.5, weight: .bold))
            Text(text).font(.system(size: 10.5, weight: .heavy, design: .rounded))
        }
        .foregroundColor(tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(tint.opacity(0.14), in: Capsule())
    }

    private var patternPanel: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            Card(padding: 16, border: Palette.gold.opacity(0.4)) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Text("نمط ارتداد \(weapon.name)")
                            .font(.system(size: 17, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.bone)
                        Tag(text: "\(weapon.category) • \(weapon.ammo)", color: Palette.red)
                        Spacer()
                        Button {
                            withAnimation(.easeOut(duration: 0.15)) { showPattern = false }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .heavy))
                                .foregroundColor(Palette.bone)
                                .frame(width: 32, height: 32)
                                .background(Palette.soft, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    Text("كل نقطة طلقة: الصعود لفوق (+) والهزة يمين/شمال (+). مسار الرش من الطلقة 1 لآخر المخزن.")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Palette.muted)
                    GeometryReader { geo in
                        Canvas { context, size in
                            SceneArt.drawPattern(in: &context, size: size, points: pattern)
                        }
                    }
                    .frame(height: 190)
                    .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(Palette.line, lineWidth: 1))
                    .environment(\.layoutDirection, .leftToRight)
                    HStack(spacing: 12) {
                        legendDot(color: Palette.red, text: "بداية الرش")
                        legendDot(color: Palette.gold, text: "آخر الرش")
                        Spacer()
                        Text("\(weapon.name) • \(weapon.rpm) RPM • صعود \(String(format: "%.2f°", weapon.vertical))/طلقة • هزة \(String(format: "%.2f°", weapon.horizontal))")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundColor(Palette.muted)
                    }
                    Text(weapon.note)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Palette.bone.opacity(0.88))
                }
            }
            .frame(maxWidth: 560)
            .padding(.horizontal, 30)
            .environment(\.layoutDirection, .rightToLeft)
        }
    }

    private func legendDot(color: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text).font(.system(size: 10.5, weight: .bold)).foregroundColor(Palette.muted)
        }
    }

    // MARK: - Logic

    private func categoryTitleFor(_ category: String) -> String {
        switch category {
        case "AR": return "بندقيات هجومية (AR)"
        case "SMG": return "رشاشات (SMG)"
        case "LMG": return "رشاشات ثقيلة (LMG)"
        case "DMR": return "قناصات أوتو (DMR)"
        case "SR": return "قناصات (SR)"
        case "SG": return "شوزن (SG)"
        default: return category
        }
    }

    private func selectCategory(_ category: String) {
        categoryFilter = category
        let list = WeaponLibrary.weapons(in: category)
        if !list.contains(where: { $0.id == selectedWeaponID }), let first = list.first {
            selectedWeaponID = first.id
        }
        Haptics.selection()
        setupWeapon()
    }

    private func setupWeapon() {
        stopFiring()
        pattern = weapon.pattern()
        resetTrainer()
    }

    private func resetTrainer() {
        stopFiring()
        pressActive = false
        baseYaw = 0
        basePitch = 0
        recoilYaw = 0
        recoilPitch = 0
        shots = []
        shotHits = []
        hits = 0
        shotIndex = 0
        lastDrag = .zero
        smoothedVelocity = 0
        inputMove = 0
        strafeInput = 0
        lastInputTime = -10
        lastShotTime = -10
        lastHitTime = -10
        bursts = []
        tracers = []
    }

    private func beginFiring() {
        guard !isFiring else { return }
        if shotIndex >= weapon.magazine {
            resetTrainer()
            pressActive = true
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
        recoilYaw += Double(current.x - previous.x)
        recoilPitch += Double(current.y - previous.y)

        let error = hypot(cameraYaw, cameraPitch)
        let hit = error <= hitRadius
        shots.append(CGPoint(x: cameraYaw, y: cameraPitch))
        shotHits.append(hit)
        if hit { hits += 1 }
        shotIndex += 1
        shotFlash = true
        muzzleFlash = 1.0
        let nowT = Date.timeIntervalSinceReferenceDate
        lastShotTime = nowT
        let size = sceneSize
        let scale = sceneScale
        let sTarget = SceneArt.screenPoint(yaw: 0, pitch: 0, cameraYaw: cameraYaw, cameraPitch: cameraPitch, size: size, halfYaw: halfYaw, halfPitch: halfPitch)
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let impact = hit ? sTarget : center
        let muzzle = SceneArt.playerMuzzlePoint(size: size, mode: settings.cameraMode)
        let tracer = Tracer(from: muzzle, to: impact, start: nowT, scale: scale)
        tracers.append(tracer)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
            tracers.removeAll { $0.id == tracer.id }
        }
        if hit {
            lastHitTime = nowT
            let burst = HitBurst(point: sTarget, start: nowT, seed: Double.random(in: 0...10), isHead: false, dust: false, scale: scale)
            bursts.append(burst)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                bursts.removeAll { $0.id == burst.id }
            }
        } else {
            let burst = HitBurst(point: CGPoint(x: center.x + CGFloat.random(in: -18...18), y: center.y + CGFloat.random(in: 8...28)), start: nowT, seed: Double.random(in: 0...10), isHead: false, dust: true, scale: scale)
            bursts.append(burst)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                bursts.removeAll { $0.id == burst.id }
            }
        }
        Haptics.light(0.6)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
            shotFlash = false
            muzzleFlash = 0
        }
        if shotIndex >= weapon.magazine {
            stopFiring()
            pressActive = false
            Haptics.success()
        }
    }
}
