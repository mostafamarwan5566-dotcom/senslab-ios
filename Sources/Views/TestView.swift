import CoreMotion
import SwiftUI
import UIKit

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
    @State private var killsInLevel = 0
    @State private var trials: [CalibrationTrial] = []

    // Camera & target in world degrees
    @State private var cameraYaw: Double = 0
    @State private var cameraPitch: Double = 0
    @State private var targetYaw: Double = 0
    @State private var targetPitch: Double = 0
    @State private var targetSpawn = Date()
    @State private var targetHP: Double = 100
    @State private var targetDead = false
    @State private var targetDeathStart: Double = -10
    @State private var spawnToken = UUID()

    @State private var lastDrag: CGSize = .zero
    @State private var lastDragTime: Double = 0
    @State private var smoothedVelocity: Double = 0

    @State private var feedback: String?
    @State private var feedbackGood = false
    @State private var transitionTask: Task<Void, Never>?
    @State private var showFirePulse = false
    @State private var muzzleFlash = 0.0
    @StateObject private var gyro = GyroController()
    @State private var aimAssistBump: Double = 0
    @State private var targetHitFlash: CGFloat = 0
    @State private var targetRecoilKick: CGFloat = 0
    @State private var targetFiring = false
    @State private var hitMarkers: [HitMarker] = []
    @State private var damageNumbers: [DamageNumber] = []
    @State private var bursts: [HitBurst] = []
    @State private var tracers: [Tracer] = []
    @State private var banner: BannerState?
    @State private var bannerStart: Double = -10
    @State private var hitStreak = 0
    @State private var lastHitTime = Date.distantPast
    @State private var lastHeadshot = false
    @State private var lastShotTime: Double = -10
    @State private var lastHitTimeV: Double = -10
    @State private var inputMove: Double = 0
    @State private var strafeInput: Double = 0
    @State private var lastInputTime: Double = -10

    struct HitMarker: Identifiable {
        let id = UUID()
        let point: CGPoint
        let kill: Bool
        let scale: CGFloat
        let start: Double
    }

    struct DamageNumber: Identifiable {
        let id = UUID()
        let point: CGPoint
        let text: String
        let isHead: Bool
        let scale: CGFloat
        let start: Double
    }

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

    struct BannerState: Equatable {
        let text: String
        let kill: Bool
    }

    private let halfYaw = 45.0
    private let halfPitch = 26.0
    private let hitRadius = 6.0
    private let targetMaxHP = 100.0

    private var gyroAvailable: Bool { gyro.isAvailable }

    private var levelCount: Int { CalibrationEngine.levelOffsets.count }
    private var targetsPerLevel: Int { CalibrationEngine.targetsPerLevel }

    private var settings: SensSettings { model.settings }

    var body: some View {
        ZStack {
            GeometryReader { geo in
                ZStack {
                    scene(size: geo.size)
                    #if DEBUG
                    if phase == .playing {
                        Text(String(format: "YAW %.2f  PITCH %.2f", cameraYaw, cameraPitch))
                            .font(.system(size: 10, weight: .heavy, design: .monospaced))
                            .foregroundColor(Palette.gold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Palette.ink.opacity(0.65), in: Capsule())
                            .accessibilityIdentifier("cameraReadout")
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                            .padding(.top, 56)
                            .padding(.trailing, 22)
                            .environment(\.layoutDirection, .leftToRight)
                    }
                    #endif
                    hud
                    switch phase {
                    case .intro:
                        introOverlay
                    case .transition:
                        transitionOverlay
                    case .finished:
                        finishedOverlay
                    case .playing:
                        EmptyView()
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
            #if DEBUG
            if UserDefaults.standard.bool(forKey: "senslab.debugTest"), phase == .intro {
                startTest()
            } else {
                startGyroIfNeeded()
            }
            #else
            startGyroIfNeeded()
            #endif
        }
        .onDisappear {
            stopGyro()
            transitionTask?.cancel()
        }
    }

    // MARK: - Scene

    private func scene(size: CGSize) -> some View {
        TimelineView(.animation) { timeline in
            Canvas { context, canvasSize in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let sinceShot = t - lastShotTime
                let recoil = (sinceShot >= 0 && sinceShot < 1.2) ? exp(-sinceShot * 9.0) : 0
                let sinceHit = t - lastHitTimeV
                let flinch = (sinceHit >= 0 && sinceHit < 1.2) ? exp(-sinceHit * 6.5) : 0
                let firing = recoil > 0.16
                let inputAge = max(0, t - lastInputTime)
                let move = max(0, min(1, inputMove * exp(-inputAge * 5.0)))
                let strafe = strafeInput * exp(-inputAge * 3.0)
                let scale = min(canvasSize.height / 390.0, 1.6)

                SceneArt.drawSkyAndGround(
                    in: &context,
                    size: canvasSize,
                    cameraYaw: cameraYaw,
                    cameraPitch: cameraPitch,
                    halfYaw: halfYaw,
                    halfPitch: halfPitch,
                    time: t
                )
                if phase == .playing || phase == .transition {
                    let point = SceneArt.screenPoint(
                        yaw: targetYaw,
                        pitch: targetPitch,
                        cameraYaw: cameraYaw,
                        cameraPitch: cameraPitch,
                        size: canvasSize,
                        halfYaw: halfYaw,
                        halfPitch: halfPitch
                    )
                    let enemyHeight = canvasSize.height * 0.34
                    let feet = CGPoint(x: point.x, y: point.y + enemyHeight * 0.55)
                    let deathProgress = targetDead ? CGFloat(min(1, max(0, (t - targetDeathStart) / 0.55))) : 0
                    SceneArt.drawEnemy(
                        in: &context,
                        at: feet,
                        height: enemyHeight,
                        hitRatio: targetDead ? 0 : 0.30,
                        recoil: (targetFiring && !targetDead) ? CGFloat(max(0.55, recoil)) : 0,
                        firing: targetFiring && !targetDead,
                        hitFlash: CGFloat(flinch),
                        time: t,
                        flinch: CGFloat(flinch),
                        deathProgress: deathProgress,
                        hpRatio: targetDead ? -1 : CGFloat(targetHP / targetMaxHP)
                    )
                    for tracer in tracers {
                        let age = (t - tracer.start) / 0.26
                        SceneArt.drawTracer(in: &context, from: tracer.from, to: tracer.to, progress: age, scale: tracer.scale)
                    }
                    for burst in bursts {
                        let age = (t - burst.start) / 0.55
                        SceneArt.drawHitBurst(in: &context, at: burst.point, progress: age, scale: burst.scale, seed: burst.seed, isHead: burst.isHead, dust: burst.dust)
                    }
                    for marker in hitMarkers {
                        let age = (t - marker.start) / 0.32
                        SceneArt.drawHitMarker(in: &context, at: marker.point, progress: age, kill: marker.kill, scale: marker.scale)
                    }
                    for number in damageNumbers {
                        let age = (t - number.start) / 0.75
                        SceneArt.drawDamageNumber(in: &context, at: number.point, text: number.text, progress: age, isHead: number.isHead, scale: number.scale)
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
                let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                SceneArt.drawCrosshair(in: &context, at: center, scale: scale, spread: 1.0 + CGFloat(recoil * 1.1))
                if let banner {
                    let age = (t - bannerStart) / 1.0
                    SceneArt.drawKillBanner(in: &context, size: canvasSize, progress: age, text: banner.text, kill: banner.kill)
                }
            }
            .frame(width: size.width, height: size.height)
        }
    }

    // MARK: - Input

    private func lookGesture(size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard phase == .playing else { return }
                let dx = Double(value.translation.width - lastDrag.width)
                let dy = Double(value.translation.height - lastDrag.height)
                lastDrag = value.translation
                let now = Date().timeIntervalSinceReferenceDate
                let dt = max(now - lastDragTime, 0.001)
                lastDragTime = now
                let rawVelocity = abs(dx) / dt
                smoothedVelocity = smoothedVelocity * 0.6 + rawVelocity * 0.4
                inputMove = max(inputMove * 0.45, min(1, (abs(dx) + abs(dy)) / dt / 900.0))
                strafeInput = max(-1, min(1, strafeInput * 0.5 + (dx / dt) / 900.0 * 0.5))
                lastInputTime = now

                let levelFactor = exp(CalibrationEngine.levelOffsets[levelIndex])
                var accelFactor = 1.0
                if settings.horizontalSwipeAcceleration {
                    accelFactor = 1.0 + min(0.6, smoothedVelocity / 1800.0)
                }
                let degPerPointYaw = (80.0 / Double(max(size.width, 1))) * levelFactor * accelFactor
                let degPerPointPitch = (55.0 / Double(max(size.height, 1))) * levelFactor
                applyCameraDelta(yaw: dx * degPerPointYaw, pitch: -dy * degPerPointPitch)
            }
            .onEnded { _ in
                lastDrag = .zero
                smoothedVelocity = 0
            }
    }

    private func applyCameraDelta(yaw: Double, pitch: Double) {
        cameraYaw = min(halfYaw, max(-halfYaw, cameraYaw + yaw))
        cameraPitch = min(halfPitch, max(-halfPitch, cameraPitch + pitch))
    }

    private var homeButtonOnLeft: Bool {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
        return scene?.interfaceOrientation == .landscapeLeft
    }

    private func startGyroIfNeeded() {
        guard settings.gyroEnabled, gyro.isAvailable, phase == .playing else {
            gyro.stop()
            return
        }
        gyro.onRotation = { rateX, rateY, gravityX, gravityY, dt in
            guard phase == .playing else { return }
            let factor = model.settings.gyroFactorForTest()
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
            applyCameraDelta(yaw: delta.yawDeg, pitch: delta.pitchDeg)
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

    private var hud: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button {
                    transitionTask?.cancel()
                    stopGyro()
                    model.screen = .home
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundColor(Palette.bone)
                        .frame(width: 38, height: 38)
                        .background(Palette.ink.opacity(0.62), in: Circle())
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        ForEach(0..<levelCount, id: \.self) { index in
                            Capsule()
                                .fill(index < levelIndex ? Palette.red : (index == levelIndex ? Palette.bone : Palette.bone.opacity(0.25)))
                                .frame(width: index == levelIndex ? 24 : 13, height: 5)
                        }
                    }
                    Text(phase == .playing ? "جولة \(levelIndex + 1)/\(levelCount) • هدف \(min(killsInLevel + 1, targetsPerLevel))/\(targetsPerLevel)" : "اختبار الحساسية")
                        .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.bone)
                }
                Spacer(minLength: 0)

                if phase == .playing {
                    HStack(spacing: 6) {
                        hudChip(icon: "heart.fill", text: "HP \(Int(max(0, targetHP)))", tint: targetHP > 50 ? Palette.green : (targetHP > 25 ? Palette.gold : Palette.red))
                        hudChip(icon: "scope", text: "\(settings.cameraMode == "fpp" ? "FPP" : "TPP")")
                        hudChip(icon: "gyroscope", text: settings.gyroEnabled ? (gyroAvailable ? "Gyro ON" : "Gyro ✗") : "Gyro OFF", tint: settings.gyroEnabled ? Palette.green : Palette.muted)
                        hudChip(icon: "hand.point.up.left.fill", text: "\(settings.activeScopes.count) اسكوب")
                    }
                }

                if phase == .playing, let feedback {
                    Text(feedback)
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .foregroundColor(feedbackGood ? Palette.green : Palette.red)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Palette.ink.opacity(0.62), in: Capsule())
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 8)
            .safeAreaPadding(.top, 6)

            Spacer()

            if phase == .playing {
                HStack(alignment: .bottom) {
                    Text("اسحب لتحريك الكاميرا — الهدف ثابت والـHP بيقل لحد ما يقع")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundColor(Palette.bone.opacity(0.75))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(Palette.ink.opacity(0.5), in: Capsule())
                    Spacer()
                    Button {
                        fire()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [Palette.red, Palette.redDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 88, height: 88)
                                .shadow(color: Palette.red.opacity(0.55), radius: 18, y: 6)
                            Circle().stroke(Palette.bone.opacity(0.85), lineWidth: 3).frame(width: 88, height: 88)
                            VStack(spacing: 1) {
                                Image(systemName: "scope").font(.system(size: 20, weight: .bold))
                                Text("اضرب").font(.system(size: 15, weight: .heavy, design: .rounded))
                            }
                            .foregroundColor(Palette.bone)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("fireButton")
                    .scaleEffect(showFirePulse ? 0.92 : 1.0)
                    .animation(.easeOut(duration: 0.1), value: showFirePulse)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 18)
                .safeAreaPadding(.bottom, 6)
            }
        }
    }

    private func hudChip(icon: String, text: String, tint: Color = Palette.bone) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 9.5, weight: .bold))
            Text(text).font(.system(size: 10.5, weight: .heavy, design: .rounded))
        }
        .foregroundColor(tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(Palette.ink.opacity(0.55), in: Capsule())
        .overlay(Capsule().stroke(tint.opacity(0.25), lineWidth: 1))
        .environment(\.layoutDirection, .rightToLeft)
    }

    // MARK: - Overlays

    private var introOverlay: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            ScrollView {
                Card(padding: 18, border: Palette.red.opacity(0.45)) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "scope").foregroundColor(Palette.red)
                            Text("اختبار الحساسية — بالعرض زي ببجي")
                                .font(.system(size: 19, weight: .heavy, design: .rounded))
                                .foregroundColor(Palette.bone)
                            Spacer()
                            Tag(text: "18 هدف")
                        }
                        Text("الكاميرا هي اللي بتلف والمؤشر في نص الشاشة. حرّك الكاميرا بالسحب بالإصبع (ولو الجيروسكوب مفعّل ميل الموبايل يحرّكها كمان)، صوّب على الهدف واضغط «اضرب». كل هدف معاه HP 100 وثابت في مكانه: الضربة في الجسم 34 والهيدشوت 100 — الهدف بيقع لما الـHP يخلص وبعدها يظهر هدف جديد في مكان تاني. 3 جولات بسرعات مختلفة من غير ما نقولك على أنهي واحدة.")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(Palette.bone.opacity(0.9))
                            .environment(\.layoutDirection, .rightToLeft)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 8) {
                            infoTile(icon: "scope", title: "هتظبط", value: settings.activeScopesTitle)
                            infoTile(icon: "camera.fill", title: "الكاميرا", value: settings.cameraMode == "fpp" ? "FPP" : "TPP")
                            infoTile(icon: "gyroscope", title: "الجيروسكوب", value: settings.gyroEnabled ? (gyroAvailable ? "شغال ✓" : "غير متاح") : "مقفول")
                            infoTile(icon: "rectangle.on.rectangle", title: "تسريع السحب", value: settings.horizontalSwipeAcceleration ? "ON" : "OFF")
                        }
                        .environment(\.layoutDirection, .rightToLeft)

                        HStack(spacing: 10) {
                            BigButton(title: "ابدأ الاختبار", subtitle: "اضغط لما تكون جاهز", systemImage: "play.fill", style: .primary) {
                                Haptics.medium()
                                startTest()
                            }
                            BigButton(title: "رجوع", systemImage: "chevron.right", style: .dark) {
                                model.screen = .home
                            }
                            .frame(width: 130)
                        }
                    }
                }
                .frame(maxWidth: 700)
                .padding(.horizontal, 28)
                .padding(.vertical, 18)
            }
            .environment(\.layoutDirection, .rightToLeft)
        }
    }

    private func infoTile(icon: String, title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 9.5, weight: .bold)).foregroundColor(Palette.red)
                Text(title).font(.system(size: 10, weight: .bold)).foregroundColor(Palette.muted)
            }
            Text(value)
                .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                .foregroundColor(Palette.bone)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.soft, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    private var transitionOverlay: some View {
        ZStack {
            Color.black.opacity(0.42).ignoresSafeArea()
            VStack(spacing: 8) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(Palette.red)
                Text("السرعة اتغيرت — كمّل!")
                    .font(.system(size: 23, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.bone)
                Text("الجولة \(levelIndex + 2) من \(levelCount)")
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundColor(Palette.muted)
            }
            .padding(24)
            .background(Palette.ink.opacity(0.86), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .environment(\.layoutDirection, .rightToLeft)
        }
    }

    private var finishedOverlay: some View {
        let kills = trials.filter { $0.hit }.count
        let misses = trials.filter { !$0.hit }.count
        let total = max(kills + misses, 1)
        let killTimes = trials.filter { $0.hit }.map { $0.timeMs }
        let avgTime = killTimes.isEmpty ? 0 : killTimes.reduce(0, +) / Double(killTimes.count)
        return ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            Card(padding: 16, border: Palette.red.opacity(0.45)) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill").foregroundColor(Palette.green)
                        Text("خلصت الاختبار!").font(.system(size: 19, weight: .heavy, design: .rounded)).foregroundColor(Palette.bone)
                        Spacer()
                    }
                    HStack(spacing: 8) {
                        statBox(value: "\(kills)", title: "أهداف تم قضاؤها")
                        statBox(value: String(format: "%.0f ms", avgTime), title: "متوسط وقت الهدف")
                        statBox(value: "\(Int((Double(kills) / Double(total) * 100).rounded()))%", title: "الدقة")
                    }
                    .environment(\.layoutDirection, .rightToLeft)
                    if let result = model.result {
                        Text(result.headline)
                            .font(.system(size: 14, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.gold)
                            .environment(\.layoutDirection, .rightToLeft)
                    }
                    HStack(spacing: 10) {
                        BigButton(title: "شوف النتيجة الكاملة", subtitle: "نسبة النجاح والأرقام لكل منظار", systemImage: "chart.bar.fill", style: .primary) {
                            phase = .intro
                            model.screen = .result
                        }
                        BigButton(title: "إعادة الاختبار", systemImage: "arrow.counterclockwise", style: .dark) {
                            startTest()
                        }
                        .frame(width: 170)
                    }
                }
            }
            .frame(maxWidth: 640)
            .padding(.horizontal, 30)
            .environment(\.layoutDirection, .rightToLeft)
        }
    }

    private func statBox(value: String, title: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundColor(Palette.bone)
                .environment(\.layoutDirection, .leftToRight)
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(Palette.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Palette.soft, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    // MARK: - Logic

    private func startTest() {
        transitionTask?.cancel()
        trials = []
        levelIndex = 0
        killsInLevel = 0
        cameraYaw = 0
        cameraPitch = 0
        feedback = nil
        aimAssistBump = 0
        lastShotTime = -10
        lastHitTimeV = -10
        lastInputTime = -10
        inputMove = 0
        strafeInput = 0
        hitMarkers = []
        damageNumbers = []
        bursts = []
        tracers = []
        banner = nil
        targetFiring = false
        targetDead = false
        targetHP = targetMaxHP
        targetDeathStart = -10
        hitStreak = 0
        lastHitTime = Date.distantPast
        lastDrag = .zero
        smoothedVelocity = 0
        phase = .playing
        spawnTarget()
        startGyroIfNeeded()
    }

    private func spawnTarget() {
        // TPP character sits on the left side, so spawn targets to the right
        // of (or at most slightly left of) the current aim so the player
        // character never blocks the target.
        let yawOffset = Double.random(in: 12...36)
        var yaw = max(-halfYaw + 2, min(halfYaw - 2, cameraYaw + yawOffset))
        var pitch = max(-halfPitch + 4, min(halfPitch - 2, cameraPitch + Double.random(in: -8...11)))
        if yaw - cameraYaw < 4 {
            // When the camera is already at the far right, keep the target in
            // view slightly to the right if possible, otherwise dead ahead.
            yaw = min(halfYaw - 1, cameraYaw + 6)
            if yaw - cameraYaw < 1 { yaw = cameraYaw }
        }
        if abs(yaw - cameraYaw) < 4 && abs(pitch - cameraPitch) < 4 {
            pitch = min(halfPitch - 2, cameraPitch + 7)
        }
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "senslab.debugCenterTarget") {
            // Body-shot distance from the current aim (inside the 6° hit
            // radius, outside the headshot box) for automated UI tests.
            yaw = cameraYaw + 2.0
            pitch = cameraPitch - 3.5
        }
        #endif
        targetYaw = yaw
        targetPitch = pitch
        targetSpawn = Date()
        targetHP = targetMaxHP
        targetDead = false
        targetDeathStart = -10
        targetRecoilKick = 0
        targetHitFlash = 0
        targetFiring = false
        feedback = nil
        let token = UUID()
        spawnToken = token
        // Target dummy fires short bursts toward the player for realism, purely visual.
        let fireSchedule: [(Double, Bool)] = [(0.85, true), (1.0, false), (1.13, true), (1.30, false), (1.43, true), (1.62, false)]
        for (delay, on) in fireSchedule {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                if phase == .playing && spawnToken == token && !targetDead { targetFiring = on }
            }
        }
    }

    private func fire() {
        guard phase == .playing, !targetDead else { return }
        let nowT = Date.timeIntervalSinceReferenceDate
        let dx = cameraYaw - targetYaw
        let dy = cameraPitch - targetPitch
        let error = hypot(dx, dy)
        let hit = error <= hitRadius
        let headshot = hit && abs(dy) < hitRadius * 0.28 && abs(dx) < hitRadius * 0.32
        let impact = SceneArt.screenPoint(yaw: targetYaw, pitch: targetPitch, cameraYaw: cameraYaw, cameraPitch: cameraPitch, size: sceneSize, halfYaw: halfYaw, halfPitch: halfPitch)
        let scale = sceneScale
        let center = CGPoint(x: sceneSize.width / 2, y: sceneSize.height / 2)
        let muzzle = SceneArt.playerMuzzlePoint(size: sceneSize, mode: settings.cameraMode)

        lastShotTime = nowT
        let tracer = Tracer(from: muzzle, to: hit ? impact : center, start: nowT, scale: scale)
        tracers.append(tracer)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            tracers.removeAll { $0.id == tracer.id }
        }

        if hit {
            let result = TargetHealth.apply(headshot: headshot, to: targetHP)
            let dealt = result.dealt
            targetHP = result.remaining
            let killed = result.killed
            if headshot { lastHeadshot = true; Haptics.medium() } else { Haptics.light(0.8) }
            feedback = killed ? (headshot ? "هيدشوت! الهدف وقع" : "الهدف وقع!") : (headshot ? "هيدشوت!" : "إصابة ✓")
            feedbackGood = true
            targetHitFlash = 1.0
            lastHitTimeV = nowT
            let marker = HitMarker(point: impact, kill: killed, scale: scale, start: nowT)
            hitMarkers.append(marker)
            let burst = HitBurst(point: impact, start: nowT, seed: Double.random(in: 0...10), isHead: headshot || killed, dust: false, scale: scale)
            bursts.append(burst)
            let damageNumber = DamageNumber(point: CGPoint(x: impact.x + CGFloat.random(in: -18...18), y: impact.y - 16 * scale), text: "\(Int(dealt.rounded()))", isHead: headshot, scale: scale, start: nowT)
            damageNumbers.append(damageNumber)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
                damageNumbers.removeAll { $0.id == damageNumber.id }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                bursts.removeAll { $0.id == burst.id }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                hitMarkers.removeAll { $0.id == marker.id }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
                targetHitFlash = 0
            }

            if killed {
                // Trial is recorded once per killed target: time = spawn → kill,
                // error = aim error on the killing shot.
                targetDead = true
                targetFiring = false
                targetDeathStart = nowT
                let killTime = max(0, Date().timeIntervalSince(targetSpawn) * 1000.0)
                trials.append(CalibrationTrial(
                    levelIndex: levelIndex,
                    multiplier: CalibrationEngine.levelOffsets[levelIndex],
                    timeMs: killTime,
                    errorDeg: error,
                    hit: true
                ))
                killsInLevel += 1
                Haptics.success()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
                    targetRecoilKick = 0
                }
                let now = Date()
                if now.timeIntervalSince(lastHitTime) < 4.0 { hitStreak += 1 } else { hitStreak = 1 }
                lastHitTime = now
                if hitStreak == 3 || hitStreak == 5 || hitStreak == 8 {
                    let newBanner = BannerState(text: hitStreak == 8 ? "أداء أسطوري! \(hitStreak) أهداف متتالية" : "\(hitStreak) أهداف متتالية!", kill: hitStreak >= 8)
                    banner = newBanner
                    bannerStart = nowT
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        if banner == newBanner { banner = nil }
                    }
                }
                let token = spawnToken
                let levelDone = killsInLevel >= targetsPerLevel
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    guard phase == .playing, spawnToken == token else { return }
                    if levelDone {
                        advanceLevel()
                    } else {
                        spawnTarget()
                    }
                }
            } else {
                clearFeedbackLater()
            }
        } else {
            Haptics.error()
            feedback = "خطأ"
            feedbackGood = false
            // A missed shot is recorded as a miss so accuracy stays honest.
            trials.append(CalibrationTrial(
                levelIndex: levelIndex,
                multiplier: CalibrationEngine.levelOffsets[levelIndex],
                timeMs: 0,
                errorDeg: error,
                hit: false
            ))
            let burst = HitBurst(point: CGPoint(x: center.x + CGFloat.random(in: -24...24), y: center.y + CGFloat.random(in: 10...34)), start: nowT, seed: Double.random(in: 0...10), isHead: false, dust: true, scale: scale)
            bursts.append(burst)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                bursts.removeAll { $0.id == burst.id }
            }
            clearFeedbackLater()
        }
        showFirePulse = true
        muzzleFlash = 1.0
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            showFirePulse = false
            muzzleFlash = 0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            targetRecoilKick = 0
        }
    }

    private var sceneSize: CGSize {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
        return scene?.keyWindow?.bounds.size ?? CGSize(width: 852, height: 393)
    }

    private var sceneScale: CGFloat {
        min(sceneSize.height / 390.0, 1.6)
    }

    private func clearFeedbackLater() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            if phase == .playing && !targetDead { feedback = nil }
        }
    }

    private func advanceLevel() {
        feedback = nil
        targetFiring = false
        if levelIndex + 1 < levelCount {
            phase = .transition
            killsInLevel = 0
            transitionTask?.cancel()
            transitionTask = Task {
                try? await Task.sleep(nanoseconds: 950_000_000)
                if Task.isCancelled { return }
                await MainActor.run {
                    levelIndex += 1
                    cameraYaw = 0
                    cameraPitch = 0
                    lastDrag = .zero
                    smoothedVelocity = 0
                    inputMove = 0
                    strafeInput = 0
                    lastInputTime = -10
                    spawnTarget()
                    phase = .playing
                    startGyroIfNeeded()
                }
            }
        } else {
            stopGyro()
            phase = .finished
            _ = model.finishTest(trials: trials)
            Haptics.success()
        }
    }
}
