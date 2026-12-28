import XCTest

final class SensLabUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Verifies that a finger drag across the screen actually rotates the
    /// camera (yaw) and that vertical finger drags change the pitch.
    func testTouchSwipeMovesCamera() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-senslab.debugTest", "YES", "-senslab.debugCamera", "tpp"]
        app.launch()

        let readout = app.staticTexts["cameraReadout"]
        XCTAssertTrue(readout.waitForExistence(timeout: 10), "debug camera readout should exist")

        func parse(_ label: String) -> (yaw: Double, pitch: Double) {
            // Format: "YAW 0.00  PITCH 0.00"
            let parts = label.split(separator: " ").map(String.init)
            let values = parts.compactMap { Double($0) }
            return (values.first ?? 0, values.dropFirst().first ?? 0)
        }

        let before = parse(readout.label)

        // Horizontal swipe: drag from right to left across the middle of the screen.
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.72, dy: 0.55))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.30, dy: 0.55))
        start.press(forDuration: 0.05, thenDragTo: end)
        usleep(400_000)
        let afterHorizontal = parse(readout.label)
        XCTAssertGreaterThan(abs(afterHorizontal.yaw - before.yaw), 5.0, "horizontal swipe should change camera yaw, before=\(before) after=\(afterHorizontal)")

        // Vertical swipe: drag from lower middle to upper middle.
        let vStart = app.coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.72))
        let vEnd = app.coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.28))
        vStart.press(forDuration: 0.05, thenDragTo: vEnd)
        usleep(400_000)
        let afterVertical = parse(readout.label)
        XCTAssertGreaterThan(abs(afterVertical.pitch - afterHorizontal.pitch), 3.0, "vertical swipe should change camera pitch, before=\(afterHorizontal) after=\(afterVertical)")
    }

    /// Verifies the target keeps its position and HP across body hits and
    /// only respawns after it dies (HP reaches 0).
    func testTargetKeepsPositionUntilDead() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-senslab.debugTest", "YES",
            "-senslab.debugCamera", "tpp",
            "-senslab.debugCenterTarget", "YES"
        ]
        app.launch()

        let hpChip = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'HP '")).firstMatch
        XCTAssertTrue(hpChip.waitForExistence(timeout: 10), "HP chip should exist")
        XCTAssertEqual(hpChip.label, "HP 100")

        let fireButton = app.buttons["fireButton"]
        XCTAssertTrue(fireButton.waitForExistence(timeout: 5), "fire button should exist")

        func fire() {
            fireButton.tap()
            usleep(450_000)
        }

        // 1st body hit: target stays in place, HP drops to 66.
        fire()
        XCTAssertEqual(hpChip.label, "HP 66", "first body hit should leave 66 HP without switching target")
        // 2nd body hit: still the same target, HP 32.
        fire()
        XCTAssertEqual(hpChip.label, "HP 32", "second body hit should leave 32 HP without switching target")
        // 3rd body hit kills it: HP hits 0, target falls.
        fire()
        XCTAssertEqual(hpChip.label, "HP 0", "third body hit should kill the target")
        // After the death animation a fresh target respawns with full HP.
        usleep(1_800_000)
        XCTAssertEqual(hpChip.label, "HP 100", "a new target should respawn after the old one dies")
    }
}
