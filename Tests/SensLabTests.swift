import Foundation
import XCTest
@testable import SensLab

final class SensLabTests: XCTestCase {
    private func trials(level: Int, multiplier: Double, hits: Int, shots: Int, timeMs: Double, error: Double) -> [CalibrationTrial] {
        (0..<shots).map { index in
            let hit = index < hits
            return CalibrationTrial(
                levelIndex: level,
                multiplier: multiplier,
                timeMs: hit ? timeMs : timeMs * 1.3,
                errorDeg: hit ? error : max(error, 8),
                hit: hit
            )
        }
    }

    func testSettingsRoundTripAndClamp() {
        var settings = SensSettings()
        settings.set(999, for: .tpp)
        XCTAssertEqual(settings.tpp, 300)
        settings.set(-5, for: .x8)
        XCTAssertEqual(settings.x8, 1)
        XCTAssertEqual(settings.value(for: .x2), 35)
    }

    func testHigherSpeedPreferredProducesRaiseAndBoost() {
        var all: [CalibrationTrial] = []
        all += trials(level: 0, multiplier: -0.35, hits: 3, shots: 6, timeMs: 1100, error: 5.5)
        all += trials(level: 1, multiplier: 0.0, hits: 5, shots: 6, timeMs: 800, error: 3.2)
        all += trials(level: 2, multiplier: 0.35, hits: 6, shots: 6, timeMs: 600, error: 1.6)
        var settings = SensSettings()
        settings.boostEnabled = true
        settings.boostPercent = 12
        let result = CalibrationEngine.analyze(trials: all, settings: settings)
        XCTAssertGreaterThan(result.xStar, 0.12)
        XCTAssertGreaterThan(result.successChance, 0.6)
        XCTAssertLessThanOrEqual(result.successChance, 0.98)
        XCTAssertEqual(result.levels.count, 3)
        for item in result.recommendations {
            XCTAssertGreaterThan(item.recommended, item.current, "\(item.scopeTitle) should be raised")
            XCTAssertLessThanOrEqual(item.recommended, 300)
            XCTAssertGreaterThanOrEqual(item.recommended, 1)
        }
        let tpp = result.recommendations.first { $0.scopeRaw == Scope.tpp.rawValue }!
        let x8 = result.recommendations.first { $0.scopeRaw == Scope.x8.rawValue }!
        XCTAssertGreaterThan(tpp.changePercent, x8.changePercent)
    }

    func testFlatPerformanceKeepsCurrentNumbers() {
        var all: [CalibrationTrial] = []
        all += trials(level: 0, multiplier: -0.35, hits: 5, shots: 6, timeMs: 800, error: 3.0)
        all += trials(level: 1, multiplier: 0.0, hits: 5, shots: 6, timeMs: 800, error: 3.0)
        all += trials(level: 2, multiplier: 0.35, hits: 5, shots: 6, timeMs: 800, error: 3.0)
        var settings = SensSettings()
        settings.boostEnabled = false
        let result = CalibrationEngine.analyze(trials: all, settings: settings)
        XCTAssertEqual(result.xStar, 0.0, accuracy: 0.0001)
        for item in result.recommendations {
            XCTAssertEqual(item.recommended, item.current)
        }
    }

    func testSlowerPreferredLowersNumbersWithoutBoost() {
        var all: [CalibrationTrial] = []
        all += trials(level: 0, multiplier: -0.35, hits: 6, shots: 6, timeMs: 600, error: 1.5)
        all += trials(level: 1, multiplier: 0.0, hits: 4, shots: 6, timeMs: 900, error: 4.0)
        all += trials(level: 2, multiplier: 0.35, hits: 2, shots: 6, timeMs: 1200, error: 7.0)
        var settings = SensSettings()
        settings.boostEnabled = false
        let result = CalibrationEngine.analyze(trials: all, settings: settings)
        XCTAssertLessThan(result.xStar, -0.12)
        let tpp = result.recommendations.first { $0.scopeRaw == Scope.tpp.rawValue }!
        XCTAssertLessThan(tpp.recommended, tpp.current)
    }

    func testBoostAlwaysIncreasesTotalWhenEnabled() {
        var all: [CalibrationTrial] = []
        all += trials(level: 0, multiplier: -0.35, hits: 5, shots: 6, timeMs: 800, error: 3.0)
        all += trials(level: 1, multiplier: 0.0, hits: 5, shots: 6, timeMs: 800, error: 3.0)
        all += trials(level: 2, multiplier: 0.35, hits: 5, shots: 6, timeMs: 800, error: 3.0)
        var settings = SensSettings()
        settings.boostEnabled = true
        settings.boostPercent = 20
        let result = CalibrationEngine.analyze(trials: all, settings: settings)
        XCTAssertGreaterThan(result.totalX, 0.15)
        let tpp = result.recommendations.first { $0.scopeRaw == Scope.tpp.rawValue }!
        XCTAssertGreaterThan(tpp.recommended, tpp.current)
        XCTAssertGreaterThan(tpp.changePercent, 10)
    }

    func testWeaponsHaveDeterministicPatterns() {
        let all = WeaponLibrary.all
        XCTAssertGreaterThanOrEqual(all.count, 30)
        XCTAssertTrue(all.contains { $0.id == "m7" && $0.name == "M7" })
        XCTAssertTrue(all.contains { $0.id == "s12k" && $0.name == "S12K" })
        XCTAssertTrue(all.contains { $0.id == "akm" })
        XCTAssertTrue(all.contains { $0.id == "m762" })
        XCTAssertTrue(all.contains { $0.id == "ump45" })
        XCTAssertTrue(all.contains { $0.id == "dp28" })
        for weapon in all {
            let a = weapon.pattern()
            let b = weapon.pattern()
            XCTAssertEqual(a, b)
            XCTAssertEqual(a.count, weapon.magazine)
            XCTAssertGreaterThan(a.last?.y ?? 0, 0)
            for index in 1..<a.count {
                XCTAssertGreaterThanOrEqual(a[index].y, a[index - 1].y)
            }
            XCTAssertGreaterThan(weapon.rpm, 0)
            XCTAssertGreaterThan(weapon.vertical, 0)
            XCTAssertGreaterThan(weapon.horizontal, 0)
            XCTAssertFalse(weapon.ammo.isEmpty)
        }
        let m762 = all.first { $0.id == "m762" }!
        let m416 = all.first { $0.id == "m416" }!
        let s12k = all.first { $0.id == "s12k" }!
        XCTAssertGreaterThan(m762.vertical, m416.vertical)
        XCTAssertGreaterThan(s12k.vertical, m762.vertical)
        for category in WeaponLibrary.categories {
            XCTAssertFalse(WeaponLibrary.weapons(in: category).isEmpty, "category \(category) should have weapons")
        }
    }

    @MainActor
    func testSettingsReadWriteOnModel() {
        let model = AppModel.shared
        let original = model.settings
        model.settings = SensSettings()
        model.settings.set(77, for: .redDot)
        XCTAssertEqual(model.settings.value(for: .redDot), 77)
        model.settings = original
    }

    @MainActor
    func testSelectedScopesLimitRecommendations() {
        var all: [CalibrationTrial] = []
        all += trials(level: 0, multiplier: -0.35, hits: 3, shots: 6, timeMs: 1100, error: 5.5)
        all += trials(level: 1, multiplier: 0.0, hits: 5, shots: 6, timeMs: 800, error: 3.2)
        all += trials(level: 2, multiplier: 0.35, hits: 6, shots: 6, timeMs: 600, error: 1.6)
        var settings = SensSettings()
        settings.boostEnabled = false
        settings.selectedScopes = [Scope.tpp.rawValue, Scope.redDot.rawValue]
        XCTAssertEqual(settings.activeScopes, [.tpp, .redDot])
        let result = CalibrationEngine.analyze(trials: all, settings: settings)
        XCTAssertEqual(result.recommendations.count, 2)
        XCTAssertEqual(Set(result.recommendations.map { $0.scopeRaw }), Set(["tpp", "redDot"]))
        XCTAssertEqual(result.calibratedScopes ?? [], ["tpp", "redDot"])
        XCTAssertTrue(result.advice.contains { $0.contains("بدون منظار TPP") })
        // Toggling keeps at least one scope selected.
        var single = settings
        single.selectedScopes = [Scope.tpp.rawValue]
        single.toggleScope(.tpp)
        XCTAssertEqual(single.selectedScopes, [Scope.tpp.rawValue])
        single.toggleScope(.x4)
        XCTAssertTrue(single.selectedScopes.contains("x4"))
        single.selectAllScopes()
        XCTAssertEqual(single.activeScopes.count, Scope.allCases.count)
    }

    @MainActor
    func testGameplaySettingsRoundTripAndSummaries() {
        var settings = SensSettings()
        settings.cameraMode = "fpp"
        settings.gyroEnabled = true
        settings.gyroAdsEnabled = false
        settings.gyroSensitivity = 355
        settings.gyroAdsSensitivity = 120
        settings.gyroInvertYaw = true
        settings.gyroInvertPitch = true
        settings.horizontalSwipeAcceleration = true
        settings.aimAssistEnabled = false
        settings.selectedScopes = [Scope.tpp.rawValue, Scope.redDot.rawValue]
        let data = try! JSONEncoder().encode(settings)
        let decoded = try! JSONDecoder().decode(SensSettings.self, from: data)
        XCTAssertEqual(decoded.cameraMode, "fpp")
        XCTAssertTrue(decoded.gyroEnabled)
        XCTAssertFalse(decoded.gyroAdsEnabled)
        XCTAssertEqual(decoded.gyroSensitivity, 355)
        XCTAssertEqual(decoded.gyroAdsSensitivity, 120)
        XCTAssertTrue(decoded.gyroInvertYaw)
        XCTAssertTrue(decoded.gyroInvertPitch)
        XCTAssertTrue(decoded.horizontalSwipeAcceleration)
        XCTAssertFalse(decoded.aimAssistEnabled)
        XCTAssertEqual(decoded.activeScopes, [.tpp, .redDot])
        XCTAssertTrue(decoded.cameraModeTitle.contains("FPP"))
        XCTAssertTrue(decoded.gyroSummary.contains("355"))
        XCTAssertGreaterThan(decoded.gyroFactorForTest(), 1.0)
        var gyroOff = decoded
        gyroOff.gyroEnabled = false
        XCTAssertEqual(gyroOff.gyroFactorForTest(), 0)
        // Legacy payload without gameplay fields upgrades safely.
        let legacy = "{\"tpp\":123}".data(using: .utf8)!
        let upgraded = try! JSONDecoder().decode(SensSettings.self, from: legacy)
        XCTAssertEqual(upgraded.tpp, 123)
        XCTAssertEqual(upgraded.cameraMode, "tpp")
        XCTAssertTrue(upgraded.gyroEnabled)
        XCTAssertFalse(upgraded.horizontalSwipeAcceleration)
        XCTAssertEqual(upgraded.activeScopes.count, Scope.allCases.count)
    }

    func testGyroMapperSignsAndBothAxes() {
        let degPerRad = 180.0 / Double.pi
        let dt = 0.5
        // Home button on the left (UIInterfaceOrientation.landscapeLeft):
        // device +X points to world-down on screen, so gravity ≈ (+1, 0, 0)
        // and screen-up U = -X. Positive rotation about +X pans right and
        // positive rotation about +Y tilts the camera up.
        let leftYaw = GyroMapper.delta(rateX: 1.0, rateY: 0, gravityX: 1, gravityY: 0, fallbackHomeButtonOnLeft: true, factor: 1.0, dt: dt)
        XCTAssertEqual(leftYaw.yawDeg, degPerRad * dt, accuracy: 0.0001)
        XCTAssertEqual(leftYaw.pitchDeg, 0, accuracy: 0.0001)
        let leftPitch = GyroMapper.delta(rateX: 0, rateY: 1.0, gravityX: 1, gravityY: 0, fallbackHomeButtonOnLeft: true, factor: 1.0, dt: dt)
        XCTAssertEqual(leftPitch.pitchDeg, degPerRad * dt, accuracy: 0.0001)
        XCTAssertEqual(leftPitch.yawDeg, 0, accuracy: 0.0001)
        // Home button on the right (UIInterfaceOrientation.landscapeRight):
        // device +X points to world-up, so gravity ≈ (-1, 0, 0) and both
        // axis signs flip automatically from gravity.
        let rightYaw = GyroMapper.delta(rateX: 1.0, rateY: 0, gravityX: -1, gravityY: 0, fallbackHomeButtonOnLeft: false, factor: 1.0, dt: dt)
        XCTAssertEqual(rightYaw.yawDeg, -degPerRad * dt, accuracy: 0.0001)
        let rightPitch = GyroMapper.delta(rateX: 0, rateY: 1.0, gravityX: -1, gravityY: 0, fallbackHomeButtonOnLeft: false, factor: 1.0, dt: dt)
        XCTAssertEqual(rightPitch.pitchDeg, -degPerRad * dt, accuracy: 0.0001)
        // Gravity-derived axes also handle an arbitrary orientation (phone
        // rotated 45° in the screen plane): g = (√½, √½, 0) → U = (-√½, -√½).
        let diag = GyroMapper.delta(rateX: 1.0, rateY: -1.0, gravityX: 0.70710678, gravityY: 0.70710678, fallbackHomeButtonOnLeft: true, factor: 1.0, dt: 1.0)
        // yawRight = -(1*-√½ + -1*-√½) = 0 ; pitchUp = 1*-√½ - (-1*-√½) = -√2
        XCTAssertEqual(diag.yawDeg, 0, accuracy: 0.001)
        XCTAssertEqual(diag.pitchDeg, -2.0 * 0.70710678 * degPerRad, accuracy: 0.001)
        // Flat phone falls back to the interface orientation (Home button left).
        let flat = GyroMapper.delta(rateX: 1.0, rateY: 1.0, gravityX: 0, gravityY: 0, fallbackHomeButtonOnLeft: true, factor: 1.0, dt: dt)
        XCTAssertEqual(flat.yawDeg, degPerRad * dt, accuracy: 0.0001)
        XCTAssertEqual(flat.pitchDeg, degPerRad * dt, accuracy: 0.0001)
        let flatRight = GyroMapper.delta(rateX: 1.0, rateY: 1.0, gravityX: 0, gravityY: 0, fallbackHomeButtonOnLeft: false, factor: 1.0, dt: dt)
        XCTAssertEqual(flatRight.yawDeg, -degPerRad * dt, accuracy: 0.0001)
        XCTAssertEqual(flatRight.pitchDeg, -degPerRad * dt, accuracy: 0.0001)
        // Factor scales the delta, dt scales the delta.
        let slow = GyroMapper.delta(rateX: 1.0, rateY: 1.0, gravityX: 1, gravityY: 0, fallbackHomeButtonOnLeft: true, factor: 0.5, dt: 1.0 / 60.0)
        XCTAssertEqual(slow.yawDeg, degPerRad * 0.5 / 60.0, accuracy: 0.0001)
        // User inversion toggles.
        let invYaw = GyroMapper.delta(rateX: 1.0, rateY: 0, gravityX: 1, gravityY: 0, fallbackHomeButtonOnLeft: true, factor: 1.0, dt: dt, invertYaw: true)
        XCTAssertEqual(invYaw.yawDeg, -degPerRad * dt, accuracy: 0.0001)
        let invPitch = GyroMapper.delta(rateX: 0, rateY: 1.0, gravityX: 1, gravityY: 0, fallbackHomeButtonOnLeft: true, factor: 1.0, dt: dt, invertPitch: true)
        XCTAssertEqual(invPitch.pitchDeg, -degPerRad * dt, accuracy: 0.0001)
    }

    func testTargetHealthDamageAndKill() {
        // Body shots: 34 damage each → 3 hits to kill, target stays alive after 2.
        var hp = TargetHealth.maxHP
        var first = TargetHealth.apply(headshot: false, to: hp)
        XCTAssertFalse(first.killed)
        XCTAssertEqual(first.dealt, 34)
        XCTAssertEqual(first.remaining, 66)
        hp = first.remaining
        var second = TargetHealth.apply(headshot: false, to: hp)
        XCTAssertFalse(second.killed)
        XCTAssertEqual(second.remaining, 32)
        hp = second.remaining
        var third = TargetHealth.apply(headshot: false, to: hp)
        XCTAssertTrue(third.killed)
        XCTAssertEqual(third.dealt, 32, "last hit shows only the HP the target had left")
        XCTAssertEqual(third.remaining, 0)
        // Headshot always kills in one hit.
        let head = TargetHealth.apply(headshot: true, to: TargetHealth.maxHP)
        XCTAssertTrue(head.killed)
        XCTAssertEqual(head.dealt, 100)
        XCTAssertEqual(head.remaining, 0)
    }

    @MainActor
    func testPresetsSaveApplyDelete() {
        let model = AppModel.shared
        let originalSettings = model.settings
        let originalPresets = model.presets
        model.settings = SensSettings()
        model.settings.set(55, for: .redDot)
        model.settings.toggleScope(.x8)
        let preset = model.savePreset(named: "Unit Test Preset")
        XCTAssertTrue(model.presets.contains { $0.id == preset.id })
        XCTAssertEqual(preset.settings.redDot, 55)
        XCTAssertFalse(preset.settings.selectedScopes.contains("x8"))
        model.settings.set(11, for: .redDot)
        model.applyPreset(preset)
        XCTAssertEqual(model.settings.redDot, 55)
        model.deletePreset(preset)
        XCTAssertFalse(model.presets.contains { $0.id == preset.id })
        model.settings = originalSettings
        model.presets = originalPresets
    }
}
