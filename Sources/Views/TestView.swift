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
    @State private var targetIndex = 0
    @State private var trials: [CalibrationTrial] = []

    // Camera & target in world degrees
    @State private var cameraYaw: Double = 0
    @State private var cameraPitch: Double = 0
    @State private var targetYaw: Double = 0
    @State private var targetPitch: Double = 0
    @State private var targetSpawn = Date()

    @State private var lastDrag: CGSize = .zero
    @State private var lastDragTime: Double = 0
    @State private var smoothedVelocity: Double = 0

    @State private var feedback: String?
    @State private var feedbackGood = false
    @State private var transitionTask: Task<Void, Never>?
    @State private var showFirePulse = false
    @State private var muzzleFlash = 0.0
    @State private var gyroAvailable = false
    @State private var gyroActive = false
    @State private var aimAssistBump: Double = 0

    private let halfYaw = 45.0
    private let halfPitch = 26.0
    private let hitRadius = 6.0
    private let motion = CMMotionManager()

    private var levelCount: Int { CalibrationEngine.levelOffsets.count }
    private var targetsPerLevel: Int { CalibrationEngine.targetsPerLevel }

    private var settings: SensSettings { model.settings }

    var body: some View {
        ZStack {
            GeometryReader { geo in
                ZStack {
                    scene(size: geo.size)
                        .contentShape(Rectangle())
                        .gesture(lookGesture(size: geo.size))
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
            }
        }
        .ignoresSafeArea()
        .onAppear {
            gyroAvailable = motion.isDeviceMotionAvailable
            startGyroIfNeeded()
        }
        .onDisappear {
            stopGyro()
            transitionTask?.cancel()
        }
    }

    // MARK: - Scene

    private func scene(size: CGSize) -> some View {
        Canvas { context, canvasSize in
            SceneArt.drawWorld(
                in: &context,
                size: canvasSize,
                cameraYaw: cameraYaw,
                cameraPitch: cameraPitch,
                halfYaw: halfYaw,
                halfPitch: halfPitch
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
                SceneArt.drawEnemy(in: &context, at: point, height: enemyHeight, hitRatio: 0.34)
            }
            let bob = sin(Date().timeIntervalSinceReferenceDate * 2.2) * 1.6
            SceneArt.drawPlayer(in: &context, size: canvasSize, mode: settings.cameraMode, recoilKick: CGFloat(muzzleFlash * 6), bob: CGFloat(bob))
            let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
            let scale = min(canvasSize.height / 390.0, 1.6)
            SceneArt.drawCrosshair(in: &context, at: center, scale: scale)
            if muzzleFlash > 0.05 {
                let flashPoint = CGPoint(x: canvasSize.width / 2 + 4, y: canvasSize.height / 2 - 6)
                SceneArt.drawMuzzleFlash(in: &context, at: flashPoint, scale: scale * 1.6, seed: muzzleFlash)
            }
            // Dark corner vignette
            context.fill(
                Path(CGRect(origin: .zero, size: canvasSize)),
                with: .radialGradient(
                    Gradient(colors: [.clear, .clear, Color.black.opacity(0.35)]),
                    center: CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2),
                    startRadius: 0,
                    endRadius: max(canvasSize.width, canvasSize.height) * 0.72
                )
            )
        }
        .frame(width: size.width, height: size.height)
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

    private func startGyroIfNeeded() {
        stopGyro()
        guard settings.gyroEnabled, motion.isDeviceMotionAvailable, phase == .playing else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 60.0
        motion.startDeviceMotionUpdates(to: .main) { data, _ in
            guard let data = data, phase == .playing else { return }
            let factor = settings.gyroFactorForTest()
            guard factor > 0 else { return }
            // In landscape the screen-normal axis (z) is the yaw axis.
            let yawDegreesPerSecond = -data.rotationRate.z * 180.0 / .pi
            let pitchDegreesPerSecond = data.rotationRate.x * 180.0 / .pi
            applyCameraDelta(yaw: yawDegreesPerSecond * factor / 60.0, pitch: pitchDegreesPerSecond * factor * 0.8 / 60.0)
            gyroActive = true
        }
    }

    private func stopGyro() {
        if motion.isDeviceMotionActive { motion.stopDeviceMotionUpdates() }
        gyroActive = false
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
                    Text(phase == .playing ? "جولة \(levelIndex + 1)/\(levelCount) • هدف \(min(targetIndex + 1, targetsPerLevel))/\(targetsPerLevel)" : "اختبار الحساسية")
                        .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.bone)
                }
                Spacer(minLength: 0)

                if phase == .playing {
                    HStack(spacing: 6) {
                        hudChip(icon: "scope", text: "\(settings.cameraMode == "fpp" ? "FPP" : "TPP")")
                        hudChip(icon: "gyroscope", text: settings.gyroEnabled ? (gyroAvailable ? (gyroActive ? "Gyro ✓" : "Gyro…") : "Gyro ✗") : "Gyro OFF", tint: settings.gyroEnabled ? Palette.green : Palette.muted)
                        hudChip(icon: "rectangle.on.rectangle", text: settings.horizontalSwipeAcceleration ? "تسريع أفقي ON" : "أفقي OFF", tint: settings.horizontalSwipeAcceleration ? Palette.green : Palette.muted)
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
                    Text("اسحب لتحريك الكاميرا\(settings.gyroEnabled && gyroAvailable ? " • أو ميل الموبايل للجيروسكوب" : "")")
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
                        Text("الكاميرا هي اللي بتلف والمؤشر في نص الشاشة. حرّك الكاميرا بالسحب بالإصبع (ولو الجيروسكوب مفعّل ميل الموبايل يحرّكها كمان)، صوّب على الشخصية اللي قدامك، واضغط «اضرب». 3 جولات بسرعات مختلفة من غير ما نقولك على أنهي واحدة.")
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
        let hits = trials.filter { $0.hit }.count
        let total = max(trials.count, 1)
        let avgTime = trials.isEmpty ? 0 : trials.map { $0.timeMs }.reduce(0, +) / Double(trials.count)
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
                        statBox(value: "\(hits)/\(total)", title: "أهداف مصابة")
                        statBox(value: String(format: "%.0f ms", avgTime), title: "متوسط الوقت")
                        statBox(value: "\(Int((Double(hits) / Double(total) * 100).rounded()))%", title: "الدقة")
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
        trials = []
        levelIndex = 0
        targetIndex = 0
        cameraYaw = 0
        cameraPitch = 0
        cameraPitch = 0
        feedback = nil
        aimAssistBump = 0
        phase = .playing
        spawnTarget()
        startGyroIfNeeded()
    }

    private func spawnTarget() {
        var yaw = 0.0
        var pitch = 0.0
        for _ in 0..<30 {
            yaw = Double.random(in: -34...34)
            pitch = Double.random(in: -11...13)
            let dx = yaw - cameraYaw
            let dy = pitch - cameraPitch
            if hypot(dx, dy) >= 15 && hypot(dx, dy) <= 40 { break }
        }
        targetYaw = yaw
        targetPitch = pitch
        targetSpawn = Date()
    }

    private func fire() {
        guard phase == .playing else { return }
        let dx = cameraYaw - targetYaw
        let dy = cameraPitch - targetPitch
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
        if hit { Haptics.success() } else { Haptics.error() }
        feedback = hit ? "إصابة ✓" : "خطأ"
        feedbackGood = hit
        showFirePulse = true
        muzzleFlash = 1.0
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            showFirePulse = false
            muzzleFlash = 0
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
            if phase == .playing { feedback = nil }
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
                    cameraYaw = 0
                    cameraPitch = 0
                    lastDrag = .zero
                    smoothedVelocity = 0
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
