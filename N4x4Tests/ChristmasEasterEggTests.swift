// ChristmasEasterEggTests.swift
//
// Unit tests for:
//   - December seasonal default for AppAppearance (and user override in Settings)
//   - 24–26 December activation, cooldown, one-shot, and 06:00 nudge schedule
//   - ChristmasOrnamentSpin, ChristmasOrnamentSwing, and ChristmasShowEngine
//     (spark cap, interactive wind gusts, tap ripple, finale drain, backwards clock)

import XCTest
@testable import N4x4

final class ChristmasEasterEggTests: XCTestCase {
    private func gregorianDate(year: Int, month: Int, day: Int, hour: Int = 12,
                               timeZone: TimeZone = TimeZone(secondsFromGMT: 0)!) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        return cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    // MARK: - December seasonal default

    func testChristmasIsDefaultInDecemberAndStandardOutsideDecember() {
        let tz = TimeZone(secondsFromGMT: 0)!
        let dec1  = gregorianDate(year: 2026, month: 12, day: 1, timeZone: tz)
        let dec25 = gregorianDate(year: 2026, month: 12, day: 25, timeZone: tz)
        let dec31 = gregorianDate(year: 2026, month: 12, day: 31, timeZone: tz)
        let nov30 = gregorianDate(year: 2026, month: 11, day: 30, timeZone: tz)
        let jan1  = gregorianDate(year: 2027, month: 1, day: 1, timeZone: tz)

        XCTAssertEqual(AppAppearance.seasonalDefault(on: dec1, timeZone: tz), .christmas)
        XCTAssertEqual(AppAppearance.seasonalDefault(on: dec25, timeZone: tz), .christmas)
        XCTAssertEqual(AppAppearance.seasonalDefault(on: dec31, timeZone: tz), .christmas)
        XCTAssertEqual(AppAppearance.seasonalDefault(on: nov30, timeZone: tz), .standard)
        XCTAssertEqual(AppAppearance.seasonalDefault(on: jan1, timeZone: tz), .standard)

        // Unset (nil or empty) uses seasonal default
        XCTAssertEqual(AppAppearance(storedValue: nil, on: dec1, timeZone: tz), .christmas)
        XCTAssertEqual(AppAppearance(storedValue: "", on: dec1, timeZone: tz), .christmas)
        XCTAssertEqual(AppAppearance(storedValue: nil, on: jan1, timeZone: tz), .standard)
        XCTAssertEqual(AppAppearance(storedValue: "", on: jan1, timeZone: tz), .standard)

        // Explicit user choice in Settings overrides December default
        XCTAssertEqual(AppAppearance(storedValue: "standard", on: dec25, timeZone: tz), .standard)
        XCTAssertEqual(AppAppearance(storedValue: "fall", on: dec25, timeZone: tz), .fall)
        XCTAssertEqual(AppAppearance(storedValue: "christmas", on: jan1, timeZone: tz), .christmas)

        // Unknown future stored values still fall back safely to .standard
        XCTAssertEqual(AppAppearance(storedValue: "future-theme", on: dec25, timeZone: tz), .standard)
    }

    // MARK: - 24–26 December activation & notification

    func testCelebrationDaysAreExactlyDecember24Through26() {
        let tz = TimeZone(secondsFromGMT: 0)!
        XCTAssertFalse(ChristmasEasterEgg.isCelebrationDay(on: gregorianDate(year: 2026, month: 12, day: 23, timeZone: tz), timeZone: tz))
        XCTAssertTrue(ChristmasEasterEgg.isCelebrationDay(on: gregorianDate(year: 2026, month: 12, day: 24, timeZone: tz), timeZone: tz))
        XCTAssertTrue(ChristmasEasterEgg.isCelebrationDay(on: gregorianDate(year: 2026, month: 12, day: 25, timeZone: tz), timeZone: tz))
        XCTAssertTrue(ChristmasEasterEgg.isCelebrationDay(on: gregorianDate(year: 2026, month: 12, day: 26, timeZone: tz), timeZone: tz))
        XCTAssertFalse(ChristmasEasterEgg.isCelebrationDay(on: gregorianDate(year: 2026, month: 12, day: 27, timeZone: tz), timeZone: tz))
        // Annual recurrence across years
        XCTAssertTrue(ChristmasEasterEgg.isCelebrationDay(on: gregorianDate(year: 2030, month: 12, day: 25, timeZone: tz), timeZone: tz))
    }

    func testOneShotConsumesOnce() {
        let suite = UserDefaults(suiteName: "ChristmasEasterEggTests.oneShot")!
        suite.removePersistentDomain(forName: "ChristmasEasterEggTests.oneShot")
        XCTAssertFalse(ChristmasEasterEgg.consumeOneShot(in: suite))
        ChristmasEasterEgg.armOneShot(in: suite)
        XCTAssertTrue(ChristmasEasterEgg.consumeOneShot(in: suite))
        XCTAssertFalse(ChristmasEasterEgg.consumeOneShot(in: suite))
    }

    func testCooldownGuardsAndHandlesBackwardsClock() {
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertTrue(ChristmasEasterEgg.shouldRestartShow(lastShownAt: nil, now: t0))
        XCTAssertFalse(ChristmasEasterEgg.shouldRestartShow(lastShownAt: t0, now: t0.addingTimeInterval(30)))
        XCTAssertTrue(ChristmasEasterEgg.shouldRestartShow(lastShownAt: t0, now: t0.addingTimeInterval(90)))
        XCTAssertTrue(ChristmasEasterEgg.shouldRestartShow(lastShownAt: t0, now: t0.addingTimeInterval(-10)))
    }

    func testMorningNudgeComponents() {
        let c = ChristmasEasterEgg.nudgeComponents()
        XCTAssertEqual(c.month, 12)
        XCTAssertEqual(c.day, 24)
        XCTAssertEqual(c.hour, 6)
        XCTAssertEqual(c.minute, 0)
        XCTAssertEqual(ChristmasEasterEgg.nudgeIdentifier, "christmasNudge_1224")
    }

    // MARK: - Spin, Swing & Engine physics

    func testSpinClampsVelocityAndRelaxesToHouseSpeed() {
        let spin = ChristmasOrnamentSpin()
        spin.step(to: 0)
        spin.release(velocity: 50, at: 0)
        XCTAssertEqual(spin.omega, ChristmasOrnamentSpin.maxSpeed, accuracy: 0.001)

        var t = 0.0
        for _ in 0..<400 {
            t += 0.04
            spin.step(to: t)
        }
        XCTAssertEqual(spin.omega, ChristmasOrnamentSpin.defaultSpeed, accuracy: 0.25)
    }

    func testSwingDampsAfterShove() {
        let swing = ChristmasOrnamentSwing()
        swing.step(to: 0)
        swing.shove(impulse: 60, at: 0)
        var t = 0.0
        for _ in 0..<300 {
            t += 0.04
            swing.step(to: t)
        }
        XCTAssertLessThan(abs(swing.x), 0.5)
        XCTAssertLessThan(abs(swing.v), 0.5)
    }

    func testEngineSparkCapAndBackwardsClockSafety() {
        let engine = ChristmasShowEngine()
        let size = CGSize(width: 390, height: 844)
        engine.step(to: 10.0, in: size)

        // Repeated launches must never exceed sparkCap
        for _ in 0..<80 {
            engine.launch(at: CGPoint(x: 195, y: 220), isFinale: true)
        }
        XCTAssertLessThanOrEqual(engine.sparkCount, ChristmasShowEngine.sparkCap)

        // Backwards clock must not crash or invert flake state
        let yBefore = engine.flakes[0].y
        engine.step(to: 5.0, in: size)
        XCTAssertEqual(engine.flakes[0].y, yBefore, accuracy: 0.0001)
    }

    func testEngineWindImpulseRelaxesAndFinaleDrains() {
        let engine = ChristmasShowEngine()
        let size = CGSize(width: 390, height: 844)
        engine.step(to: 0.0, in: size)
        engine.applyWindImpulse(0.7)
        XCTAssertGreaterThan(engine.windX, 0.5)

        engine.finale(startingIn: 0.0, now: 0.0)
        XCTAssertGreaterThan(engine.pendingFinaleCount, 0)

        var t = 0.0
        for _ in 0..<250 {
            t += 0.04
            engine.step(to: t, in: size)
        }
        XCTAssertEqual(engine.pendingFinaleCount, 0)
        XCTAssertLessThan(abs(engine.windX), 0.05)
    }
}
