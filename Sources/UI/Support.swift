import CoreMotion
import UIKit
import SwiftUI

/// Retains a single CMMotionManager for the lifetime of the screen and
/// delivers device rotation rates on the main queue. In landscape the aim
/// axes are: roll around screen normal (rate.z → horizontal aim) and pitch
/// around the screen's horizontal axis (rate.y → vertical aim).
final class GyroController: ObservableObject {
    private let manager = CMMotionManager()
    /// (rotationRate.z, rotationRate.y) in radians/second
    var onRotation: ((Double, Double) -> Void)?
    private(set) var isRunning = false

    var isAvailable: Bool { manager.isDeviceMotionAvailable }

    func start() {
        guard manager.isDeviceMotionAvailable else { return }
        stop()
        manager.deviceMotionUpdateInterval = 1.0 / 60.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let self = self, let data = data else { return }
            self.onRotation?(data.rotationRate.z, data.rotationRate.y)
        }
        isRunning = true
    }

    func stop() {
        if manager.isDeviceMotionActive {
            manager.stopDeviceMotionUpdates()
        }
        isRunning = false
    }
}

enum GyroMapper {
    /// Converts device rotation rates into screen-space aim deltas (degrees).
    /// - Parameters:
    ///   - rateZ: rotation around the screen normal (roll / steering wheel) → horizontal aim
    ///   - rateY: rotation around the phone's long axis → vertical aim
    ///   - landscapeRight: true when UIInterfaceOrientation is landscapeRight
    ///   - factor: how many camera degrees per phone degree
    ///   - dt: frame time in seconds
    static func delta(rateZ: Double, rateY: Double, landscapeRight: Bool, factor: Double, dt: Double) -> (yawDeg: Double, pitchDeg: Double) {
        let screenRightSign: Double = landscapeRight ? -1.0 : 1.0
        let yaw = -rateZ * 180.0 / .pi * factor * dt
        let pitch = -rateY * screenRightSign * 180.0 / .pi * factor * dt
        return (yaw, pitch)
    }
}

enum Haptics {
    static func light(_ intensity: CGFloat = 0.5) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: intensity)
    }
    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}

actor InertiaTracker {
    private var lastTime: Double = 0
    private var lastOffset: Double = 0
    private var lastVelocity: Double = 0
    private var lastUpdate: Double = 0

    /// Call from the drag handler with the current yaw offset and time
    /// (CACurrentMediaTime or Date.timeIntervalSinceReferenceDate).
    /// Returns the smoothed angular velocity in deg/s.
    func update(offset: Double, now: Double) -> Double {
        let dt = now - lastTime
        var velocity = lastVelocity
        if lastTime > 0, dt > 0.004, dt < 0.35 {
            let raw = (offset - lastOffset) / dt
            velocity = raw * 0.65 + lastVelocity * 0.35
        } else if dt >= 0.35 {
            velocity *= 0.6
        }
        lastTime = now
        lastOffset = offset
        lastVelocity = velocity
        lastUpdate = now
        return velocity
    }

    func reset() {
        lastTime = 0
        lastOffset = 0
        lastVelocity = 0
        lastUpdate = 0
    }
}

struct LandscapeContainer<Content: View>: View {
    var onBack: (() -> Void)? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width >= geo.size.height
            ZStack {
                AppBackground()
                if isLandscape {
                    content()
                        .frame(width: geo.size.width, height: geo.size.height)
                } else {
                    VStack(spacing: 18) {
                        Spacer()
                        ZStack {
                            Circle().fill(Palette.red.opacity(0.16)).frame(width: 110, height: 110)
                            Image(systemName: "rotate.right")
                                .font(.system(size: 46, weight: .bold))
                                .foregroundColor(Palette.red)
                        }
                        Text("لف الموبايل بالعرض")
                            .font(.system(size: 22, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.bone)
                        Text("الاختبار والساحة بيتلعبوا بالعرض زي ببجي. اقفل قفل التدوير من الكنترول سنتر لو الشاشة مش بتلف، وبعدين لف الموبايل.")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundColor(Palette.muted)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 34)
                        Spacer()
                        if let onBack {
                            Button("رجوع") { onBack() }
                                .font(.system(size: 15, weight: .heavy, design: .rounded))
                                .foregroundColor(Palette.bone)
                                .padding(.horizontal, 26)
                                .padding(.vertical, 12)
                                .background(Palette.soft, in: Capsule())
                                .buttonStyle(.plain)
                                .padding(.bottom, 26)
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
    }
}
