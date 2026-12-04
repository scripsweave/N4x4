// ChristmasActivation.swift
//
// Pure-Foundation activation logic for the 24–26 December easter egg, kept
// free of SwiftUI so it is unit-testable (N4x4Tests/ChristmasEasterEggTests.swift).
// The visuals live in ChristmasEasterEgg.swift.

import Foundation

enum ChristmasEasterEgg {
    /// Manual one-shot flag (useful for debug/preview testing). Consuming
    /// clears the key so a device can never stick in holiday celebration mode.
    static let oneShotDefaultsKey = "christmasOneShotPending"

    static func armOneShot(in defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: oneShotDefaultsKey)
    }

    static func consumeOneShot(in defaults: UserDefaults = .standard) -> Bool {
        guard defaults.bool(forKey: oneShotDefaultsKey) else { return false }
        defaults.removeObject(forKey: oneShotDefaultsKey)
        return true
    }

    /// 24–26 December (Gregorian, device-local time zone), recurring annually.
    /// Always active on those dates regardless of the user's Settings appearance.
    static let celebrationMonth = 12
    static let celebrationDays: ClosedRange<Int> = 24...26

    static func isCelebrationDay(on date: Date = Date(),
                                 timeZone: TimeZone = .current) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let c = calendar.dateComponents([.month, .day], from: date)
        guard let month = c.month, let day = c.day else { return false }
        return month == celebrationMonth && celebrationDays.contains(day)
    }

    // MARK: - Show cooldown

    /// Re-arriving at Home within 90 s keeps the ambient snowfall & sparkle
    /// going without restacking the opening gala finale and greeting rise.
    static let showCooldown: TimeInterval = 90

    static func shouldRestartShow(lastShownAt: Date?,
                                  now: Date = Date(),
                                  cooldown: TimeInterval = showCooldown) -> Bool {
        guard let last = lastShownAt else { return true }
        let elapsed = now.timeIntervalSince(last)
        return elapsed < 0 || elapsed >= cooldown
    }

    // MARK: - Morning nudge

    /// 06:00 local on 24 December, yearly repeating, outside the workout-reminder
    /// toggle (same pattern as the 2 August birthday nudge).
    static let nudgeMonth = 12
    static let nudgeDay = 24
    static let nudgeHour = 6
    static let nudgeIdentifier = "christmasNudge_1224"

    static func nudgeComponents() -> DateComponents {
        DateComponents(month: nudgeMonth, day: nudgeDay, hour: nudgeHour, minute: 0)
    }
}
