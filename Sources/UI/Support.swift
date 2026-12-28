import CoreMotion
import UIKit
import SwiftUI

/// Retains a single CMMotionManager for the lifetime of the screen and
/// delivers device rotation rates on the main queue.
///
/// In landscape the phone's short axis (device X) is vertical on screen and
/// its long axis (device Y) is horizontal on screen. Which device axis points
/// "up" on screen depends on which way the phone is held, so the gravity
/// vector is delivered as well and the mapper derives the screen axes from it.
/// Device Z (the in-plane "steering wheel" twist) must NOT be used for aiming.
final class GyroController: ObservableObject {
    private let manager = CMMotionManager()
    /// (rotationRateX, rotationRateY, gravityX, gravityY, dtSeconds)
    /// rotation rates in radians/second, gravity in g units (device frame).
    var onRotation: ((Double, Double, Double, Double, Double) -> Void)?
    private(set) var isRunning = false
    private var lastTimestamp: TimeInterval?

    var isAvailable: Bool { manager.isDeviceMotionAvailable }

    func start() {
        guard manager.isDeviceMotionAvailable else { return }
        stop()
        lastTimestamp = nil
        manager.deviceMotionUpdateInterval = 1.0 / 60.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let self = self, let data = data else { return }
            let timestamp = data.timestamp
            var dt = 1.0 / 60.0
            if let last = self.lastTimestamp {
                let raw = timestamp - last
                if raw > 0, raw < 0.12 { dt = raw }
            }
            self.lastTimestamp = timestamp
            self.onRotation?(data.rotationRate.x, data.rotationRate.y, data.gravity.x, data.gravity.y, dt)
        }
        isRunning = true
    }

    func stop() {
        if manager.isDeviceMotionActive {
            manager.stopDeviceMotionUpdates()
        }
        lastTimestamp = nil
        isRunning = false
    }
}

enum GyroMapper {
    /// Converts device rotation rates into screen-space aim deltas (degrees).
    ///
    /// The screen-space "up" axis is derived from gravity projected on the
    /// device XY plane (screen plane): `U = -normalize(gravity.x, gravity.y)`.
    /// `R = U × O` (O = device +Z, out of the screen) gives the screen-right
    /// axis. Then:
    /// - pan right  = rotation about -U → `-(rateX*Ux + rateY*Uy)`
    /// - tilt up    = rotation about +R → `rateX*Uy - rateY*Ux`
    ///
    /// This works for both landscape orientations (and even while rotating the
    /// phone) without relying on interface-orientation naming. When the phone
    /// is nearly flat (gravity has almost no XY component) it falls back to
    /// the interface orientation.
    ///
    /// - Parameters:
    ///   - rateX, rateY: device rotation rates in rad/s (device X/Y axes).
    ///   - gravityX, gravityY: device gravity vector in g units.
    ///   - fallbackHomeButtonOnLeft: true when UIInterfaceOrientation is
    ///     `.landscapeLeft` (used only when the phone lies flat).
    ///   - factor: camera degrees per phone degree.
    ///   - dt: seconds since the previous motion sample.
    static func delta(rateX: Double, rateY: Double, gravityX: Double = 1, gravityY: Double = 0, fallbackHomeButtonOnLeft: Bool = true, factor: Double, dt: Double, invertYaw: Bool = false, invertPitch: Bool = false) -> (yawDeg: Double, pitchDeg: Double) {
        let gLen = hypot(gravityX, gravityY)
        let ux: Double
        let uy: Double
        if gLen > 0.35 {
            // Gravity points to world-down; screen-up is the opposite vector
            // in the device XY plane.
            ux = -gravityX / gLen
            uy = -gravityY / gLen
        } else {
            // Phone is almost flat: use the interface orientation.
            ux = fallbackHomeButtonOnLeft ? -1.0 : 1.0
            uy = 0
        }
        // Screen-right R = U × O with O = (0, 0, 1) → (Uy, -Ux, 0)
        let yawRightRate = -(rateX * ux + rateY * uy)
        let pitchUpRate = rateX * uy - rateY * ux
        let degPerRad = 180.0 / .pi
        var yaw = yawRightRate * degPerRad * factor * dt
        var pitch = pitchUpRate * degPerRad * factor * dt
        if invertYaw { yaw = -yaw }
        if invertPitch { pitch = -pitch }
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
