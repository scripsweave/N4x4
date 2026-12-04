// ChristmasEasterEgg.swift
//
// 24–26 December annual easter egg — Royal Gilded Ruby Ornament + multi-layer
// interactive falling snow. Inspired by BirthdayEasterEgg.swift:
//   - Home screen only; tapping the ornament still starts the workout.
//   - Always active on 24–26 Dec regardless of Settings appearance.
//   - Programmatic Canvas + CoreHaptics; zero external dependencies.
//
// Gestures:
//   - Tap the ornament       → starts the workout (unchanged contract)
//   - Drag / flick ornament  → grabs & spins it on its gold chain, whips room
//                              caustics around, and sweeps a wind gust through
//                              the falling snow
//   - Long-press (≥ 0.7 s)   → Grand Gala Cascade (champagne-gold & ruby bursts
//                              + shimmering snow flurry)
//   - Tap anywhere else      → champagne-gold starburst + radial snow ripple

import SwiftUI
import CoreHaptics
import UserNotifications

// MARK: - Palette

private struct XRGB {
    let r, g, b: Double
    func color(_ a: Double = 1) -> Color {
        Color(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

private let xRuby      = XRGB(r: 1.00, g: 0.23, b: 0.36)
private let xCranberry = XRGB(r: 0.90, g: 0.35, b: 0.42)
private let xGold      = XRGB(r: 0.96, g: 0.80, b: 0.45)
private let xChampagne = XRGB(r: 1.00, g: 0.95, b: 0.80)
private let xFrost     = XRGB(r: 0.84, g: 0.95, b: 0.98)
private let xEmerald   = XRGB(r: 0.20, g: 0.68, b: 0.46)

// MARK: - Spin physics (pure Foundation, unit-tested)

final class ChristmasOrnamentSpin {
    static let defaultSpeed: Double = 0.72
    static let maxSpeed: Double = 10.0
    static let relaxTau: Double = 4.0

    private(set) var angle: Double = 0.4
    private(set) var omega: Double = defaultSpeed
    private(set) var isGrabbed = false
    private var lastTime: Double?

    func step(to now: Double) {
        defer { lastTime = now }
        guard let prev = lastTime else { return }
        let dt = min(0.05, max(0, now - prev))
        guard !isGrabbed, dt > 0 else { return }
        let decay = exp(-dt / Self.relaxTau)
        omega = Self.defaultSpeed + (omega - Self.defaultSpeed) * decay
        angle += omega * dt
    }

    func grab(at now: Double) {
        step(to: now)
        isGrabbed = true
        omega = 0
    }

    func drag(deltaAngle: Double, at now: Double) {
        if !isGrabbed { grab(at: now) }
        angle += deltaAngle
        lastTime = now
    }

    func release(velocity: Double, at now: Double) {
        isGrabbed = false
        omega = max(-Self.maxSpeed, min(Self.maxSpeed, velocity))
        lastTime = now
    }
}

// MARK: - Pendulum sway physics (pure Foundation, unit-tested)

final class ChristmasOrnamentSwing {
    static let omega0: Double = 4.1
    static let damping: Double = 1.65
    static let maxOffset: Double = 26.0
    static let ambientAmp: Double = 2.2

    private(set) var x: Double = 0
    private(set) var v: Double = 0
    private var lastTime: Double?
    private var lastT: Double = 0

    var offset: Double {
        let ambient = Self.ambientAmp * (0.65 * sin(lastT * 0.92) + 0.35 * sin(lastT * 1.54 + 1.1))
        return max(-Self.maxOffset, min(Self.maxOffset, x + ambient))
    }

    /// Subtle upward arc rise as the ornament swings out from vertical.
    func rise(wireLength: Double) -> Double {
        let len = max(80, wireLength)
        let dx = offset
        return min(8, (dx * dx) / (2 * len))
    }

    func shove(impulse: Double, at now: Double) {
        step(to: now)
        v = max(-110, min(110, v + impulse))
    }

    func step(to now: Double) {
        lastT = now
        defer { lastTime = now }
        guard let prev = lastTime else { return }
        let dt = min(0.05, max(0, now - prev))
        guard dt > 0 else { return }
        let a = -Self.omega0 * Self.omega0 * x - Self.damping * v
        v += a * dt
        x += v * dt
        if abs(x) > Self.maxOffset {
            x = x > 0 ? Self.maxOffset : -Self.maxOffset
            v *= -0.35
        }
    }
}

// MARK: - Haptics

final class ChristmasHaptics {
    private var engine: CHHapticEngine?
    private var spinPlayer: CHHapticAdvancedPatternPlayer?
    private var spinPlaying = false
    private let tapFallback = UIImpactFeedbackGenerator(style: .soft)

    private func ensureEngine() -> CHHapticEngine? {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return nil }
        if let engine { return engine }
        guard let created = try? CHHapticEngine() else { return nil }
        created.stoppedHandler = { [weak self] _ in
            self?.spinPlayer = nil
            self?.spinPlaying = false
        }
        created.resetHandler = { [weak self] in
            self?.spinPlayer = nil
            self?.spinPlaying = false
            try? self?.engine?.start()
        }
        try? created.start()
        engine = created
        return created
    }

    func burst(strength: Double) {
        let s = Float(max(0.15, min(1.0, strength)))
        guard let engine = ensureEngine() else {
            tapFallback.impactOccurred(intensity: CGFloat(s * 0.7))
            return
        }
        let crisp = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                .init(parameterID: .hapticIntensity, value: s * 0.75),
                .init(parameterID: .hapticSharpness, value: 0.72)
            ],
            relativeTime: 0
        )
        let shimmer = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                .init(parameterID: .hapticIntensity, value: s * 0.28),
                .init(parameterID: .hapticSharpness, value: 0.45)
            ],
            relativeTime: 0.03,
            duration: 0.14
        )
        if let pattern = try? CHHapticPattern(events: [crisp, shimmer], parameters: []),
           let player = try? engine.makePlayer(with: pattern) {
            try? engine.start()
            try? player.start(atTime: CHHapticTimeImmediate)
        }
    }

    func flourish() {
        guard let engine = ensureEngine() else {
            tapFallback.impactOccurred(intensity: 0.8)
            return
        }
        let times: [TimeInterval] = [0.0, 0.14, 0.30]
        let amps: [Float] = [0.45, 0.65, 0.90]
        let events = zip(times, amps).map { t, a in
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    .init(parameterID: .hapticIntensity, value: a),
                    .init(parameterID: .hapticSharpness, value: 0.68)
                ],
                relativeTime: t
            )
        }
        if let pattern = try? CHHapticPattern(events: events, parameters: []),
           let player = try? engine.makePlayer(with: pattern) {
            try? engine.start()
            try? player.start(atTime: CHHapticTimeImmediate)
        }
    }

    func updateSpin(speed: Double) {
        let excess = abs(speed) - ChristmasOrnamentSpin.defaultSpeed - 0.35
        guard excess > 0 else {
            stopSpin()
            return
        }
        let norm = Float(min(1.0, excess / (ChristmasOrnamentSpin.maxSpeed - 1.0)))
        guard let engine = ensureEngine() else { return }
        if spinPlayer == nil {
            let ev = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    .init(parameterID: .hapticIntensity, value: 0.35),
                    .init(parameterID: .hapticSharpness, value: 0.35)
                ],
                relativeTime: 0,
                duration: 30
            )
            if let pattern = try? CHHapticPattern(events: [ev], parameters: []) {
                spinPlayer = try? engine.makeAdvancedPlayer(with: pattern)
                spinPlayer?.loopEnabled = true
            }
        }
        guard let player = spinPlayer else { return }
        if !spinPlaying {
            try? engine.start()
            try? player.start(atTime: CHHapticTimeImmediate)
            spinPlaying = true
        }
        let params: [CHHapticDynamicParameter] = [
            .init(parameterID: .hapticIntensityControl, value: max(0.1, norm * 0.7), relativeTime: 0),
            .init(parameterID: .hapticSharpnessControl, value: 0.25 + norm * 0.55, relativeTime: 0)
        ]
        try? player.sendParameters(params, atTime: CHHapticTimeImmediate)
    }

    func stopSpin() {
        guard spinPlaying else { return }
        try? spinPlayer?.stop(atTime: CHHapticTimeImmediate)
        spinPlaying = false
    }
}

// MARK: - Snow + Champagne Starburst Engine (pure Foundation, unit-tested)

final class ChristmasShowEngine {
    static let sparkCap = 2000
    static let maxLiveFlashes = 5

    struct SnowFlake {
        enum Layer: Int { case far = 0, mid = 1, crystal = 2, foregroundBokeh = 3 }
        var x: Double          // normalized 0...1
        var y: Double          // normalized 0...1
        var vx: Double = 0     // normalized/sec impulse from wind/taps
        var vy: Double         // base fall speed (normalized/sec)
        var radius: Double     // pt
        var opacity: Double
        var phase: Double
        var driftFreq: Double
        var driftAmp: Double
        var spin: Double       // crystal rotation angle
        var spinRate: Double
        var layer: Layer
        var isGoldDust: Bool
    }

    struct Spark {
        var x: Double
        var y: Double
        var px: Double
        var py: Double
        var vx: Double
        var vy: Double
        var life: Double
        var decay: Double
        var gravity: Double
        var radius: Double
        fileprivate var color: XRGB
    }

    struct Flash {
        var x: Double
        var y: Double
        fileprivate var color: XRGB
        var life: Double
    }

    struct ScheduledBurst {
        var fireAt: Double
        var nx: Double
        var ny: Double
        var count: Int
        var isFinale: Bool
    }

    private(set) var flakes: [SnowFlake] = []
    private(set) var sparks: [Spark] = []
    private(set) var flashes: [Flash] = []
    private(set) var windX: Double = 0
    private(set) var flurryBoost: Double = 0
    private var scheduled: [ScheduledBurst] = []
    private var nextAmbientAt: Double = 2.0
    private var lastTime: Double?
    private var bounds: CGSize = CGSize(width: 390, height: 844)

    var onBurst: ((Double) -> Void)?

    // Test surface
    var sparkCount: Int { sparks.count }
    var pendingFinaleCount: Int { scheduled.count }

    init() {
        seedSnow()
    }

    private func seedSnow() {
        flakes.removeAll(keepingCapacity: true)
        flakes.reserveCapacity(163)

        // Deterministic golden-ratio distribution so launch frames always look balanced
        func hash(_ i: Int, _ salt: Double) -> Double {
            let v = sin(Double(i) * 12.9898 + salt * 78.233) * 43758.5453
            return v - floor(v)
        }

        // 55 far mist flakes
        for i in 0..<55 {
            flakes.append(SnowFlake(
                x: hash(i, 1.1), y: hash(i, 2.3),
                vy: 0.018 + hash(i, 3.7) * 0.018,
                radius: 0.9 + hash(i, 4.1) * 0.9,
                opacity: 0.22 + hash(i, 5.2) * 0.26,
                phase: hash(i, 6.4) * .pi * 2,
                driftFreq: 0.35 + hash(i, 7.1) * 0.35,
                driftAmp: 0.008 + hash(i, 8.3) * 0.010,
                spin: 0, spinRate: 0,
                layer: .far, isGoldDust: false
            ))
        }

        // 42 mid luminous flakes
        for i in 0..<42 {
            flakes.append(SnowFlake(
                x: hash(i + 100, 1.3), y: hash(i + 100, 2.7),
                vy: 0.036 + hash(i + 100, 3.9) * 0.028,
                radius: 1.7 + hash(i + 100, 4.5) * 1.4,
                opacity: 0.48 + hash(i + 100, 5.1) * 0.36,
                phase: hash(i + 100, 6.2) * .pi * 2,
                driftFreq: 0.55 + hash(i + 100, 7.3) * 0.45,
                driftAmp: 0.014 + hash(i + 100, 8.1) * 0.014,
                spin: 0, spinRate: 0,
                layer: .mid, isGoldDust: false
            ))
        }

        // 18 delicate 6-spoke frost crystals
        for i in 0..<18 {
            flakes.append(SnowFlake(
                x: hash(i + 200, 1.7), y: hash(i + 200, 2.9),
                vy: 0.028 + hash(i + 200, 3.3) * 0.024,
                radius: 3.4 + hash(i + 200, 4.7) * 2.8,
                opacity: 0.46 + hash(i + 200, 5.6) * 0.34,
                phase: hash(i + 200, 6.9) * .pi * 2,
                driftFreq: 0.45 + hash(i + 200, 7.7) * 0.35,
                driftAmp: 0.016 + hash(i + 200, 8.9) * 0.012,
                spin: hash(i + 200, 9.1) * .pi * 2,
                spinRate: (hash(i + 200, 9.7) - 0.5) * 0.9,
                layer: .crystal, isGoldDust: false
            ))
        }

        // 20 foreground soft bokeh snow orbs (rendered in light-spill layer above cards)
        for i in 0..<20 {
            flakes.append(SnowFlake(
                x: hash(i + 300, 1.9), y: hash(i + 300, 2.1),
                vy: 0.062 + hash(i + 300, 3.1) * 0.044,
                radius: 4.5 + hash(i + 300, 4.9) * 5.2,
                opacity: 0.16 + hash(i + 300, 5.3) * 0.22,
                phase: hash(i + 300, 6.1) * .pi * 2,
                driftFreq: 0.6 + hash(i + 300, 7.2) * 0.4,
                driftAmp: 0.020 + hash(i + 300, 8.5) * 0.016,
                spin: 0, spinRate: 0,
                layer: .foregroundBokeh, isGoldDust: false
            ))
        }

        // 28 warm champagne-gold shimmer dust flecks
        for i in 0..<28 {
            flakes.append(SnowFlake(
                x: hash(i + 400, 1.4), y: hash(i + 400, 2.5),
                vy: 0.020 + hash(i + 400, 3.5) * 0.022,
                radius: 1.0 + hash(i + 400, 4.2) * 1.3,
                opacity: 0.36 + hash(i + 400, 5.8) * 0.40,
                phase: hash(i + 400, 6.7) * .pi * 2,
                driftFreq: 0.8 + hash(i + 400, 7.9) * 0.6,
                driftAmp: 0.012 + hash(i + 400, 8.2) * 0.012,
                spin: 0, spinRate: 0,
                layer: .foregroundBokeh, isGoldDust: true
            ))
        }
    }

    func applyWindImpulse(_ impulse: Double) {
        windX = max(-0.85, min(0.85, windX + impulse))
        flurryBoost = min(1.0, flurryBoost + abs(impulse) * 0.45)
    }

    /// Launches a champagne-gold & ruby starburst at a screen point and sends a
    /// gentle radial ripple through nearby snowflakes.
    func launch(at point: CGPoint, isFinale: Bool = false) {
        let count = isFinale ? 52 : 34
        explode(at: point, count: count, isFinale: isFinale)
        guard bounds.width > 1, bounds.height > 1 else { return }
        let nx = Double(point.x / bounds.width)
        let ny = Double(point.y / bounds.height)
        for i in flakes.indices {
            let dx = flakes[i].x - nx
            let dy = flakes[i].y - ny
            let d2 = dx * dx + dy * dy
            if d2 > 0.0001 && d2 < 0.06 {
                let push = (0.06 - d2) * 3.8
                let inv = 1.0 / sqrt(d2)
                flakes[i].vx += dx * inv * push
            }
        }
    }

    /// Schedules the multi-burst Grand Gala Cascade (arrival & long-press).
    func finale(startingIn delay: Double = 0, now: Double? = nil) {
        let base = (now ?? lastTime ?? 0) + max(0, delay)
        flurryBoost = 1.0
        let specs: [(Double, Double, Double, Int)] = [
            (0.00, 0.22, 0.22, 46),
            (0.24, 0.78, 0.20, 46),
            (0.50, 0.50, 0.16, 56),
            (0.78, 0.28, 0.34, 42),
            (1.04, 0.72, 0.32, 42),
            (1.32, 0.50, 0.24, 64)
        ]
        for (offset, nx, ny, count) in specs {
            scheduled.append(ScheduledBurst(
                fireAt: base + offset, nx: nx, ny: ny, count: count, isFinale: true
            ))
        }
    }

    private func explode(at point: CGPoint, count: Int, isFinale: Bool) {
        let palette: [XRGB] = [xGold, xChampagne, xRuby, xChampagne, xGold, xFrost]
        // Enforce sparkCap against the ENTIRE burst before appending (AGENTS.md pitfall)
        let allowed = max(0, Self.sparkCap - sparks.count)
        let emitCount = min(count, allowed)

        if emitCount > 0 {
            let isWillow = isFinale || Double.random(in: 0...1) < 0.45
            for i in 0..<emitCount {
                let angle = (Double(i) / Double(emitCount)) * .pi * 2 + Double.random(in: -0.18...0.18)
                let speed = (isWillow ? 34.0 : 52.0) + Double.random(in: 0...(isWillow ? 78.0 : 108.0))
                let col = palette[i % palette.count]
                sparks.append(Spark(
                    x: Double(point.x), y: Double(point.y),
                    px: Double(point.x), py: Double(point.y),
                    vx: cos(angle) * speed,
                    vy: sin(angle) * speed - (isWillow ? 22 : 10),
                    life: 1.0,
                    decay: isWillow ? Double.random(in: 0.48...0.74) : Double.random(in: 0.78...1.18),
                    gravity: isWillow ? 64 : 44,
                    radius: Double.random(in: 1.2...2.5),
                    color: col
                ))
            }
        }

        flashes.append(Flash(
            x: Double(point.x),
            y: Double(point.y),
            color: isFinale ? xGold : xChampagne,
            life: 1.0
        ))
        if flashes.count > Self.maxLiveFlashes {
            flashes.removeFirst(flashes.count - Self.maxLiveFlashes)
        }
        onBurst?(isFinale ? 0.9 : 0.45)
    }

    func step(to now: Double, in size: CGSize) {
        if size.width > 0 && size.height > 0 { bounds = size }
        defer { lastTime = now }
        guard let prev = lastTime else {
            nextAmbientAt = now + 2.4
            return
        }
        // Clamp BOTH ends so a backwards clock never runs physics in reverse
        let dt = min(0.05, max(0, now - prev))
        guard dt > 0 else { return }

        // Exponential relaxation of interactive wind & flurry
        windX *= exp(-dt / 2.6)
        if abs(windX) < 0.001 { windX = 0 }
        flurryBoost = max(0, flurryBoost - dt * 0.28)

        // Fire scheduled finale bursts
        if !scheduled.isEmpty && bounds.width > 0 && bounds.height > 0 {
            var remaining: [ScheduledBurst] = []
            for item in scheduled {
                if now >= item.fireAt {
                    let pt = CGPoint(x: item.nx * bounds.width, y: item.ny * bounds.height)
                    explode(at: pt, count: item.count, isFinale: item.isFinale)
                } else {
                    remaining.append(item)
                }
            }
            scheduled = remaining
        }

        // Gentle ambient champagne starburst every 2.4–4.2 s
        if now >= nextAmbientAt && bounds.width > 0 && bounds.height > 0 {
            nextAmbientAt = now + Double.random(in: 2.4...4.2)
            let pt = CGPoint(
                x: Double.random(in: 0.14...0.86) * bounds.width,
                y: Double.random(in: 0.12...0.36) * bounds.height
            )
            explode(at: pt, count: 24, isFinale: false)
        }

        // Step 4-layer falling snow + champagne dust
        let flurrySpeed = 1.0 + flurryBoost * 0.65
        for i in flakes.indices {
            let depthFactor: Double
            switch flakes[i].layer {
            case .far:             depthFactor = 0.45
            case .mid:             depthFactor = 0.85
            case .crystal:         depthFactor = 0.95
            case .foregroundBokeh: depthFactor = flakes[i].isGoldDust ? 0.75 : 1.35
            }
            let sway = sin(now * flakes[i].driftFreq + flakes[i].phase) * flakes[i].driftAmp
            let gust = windX * depthFactor
            flakes[i].vx *= exp(-dt * 2.2)
            flakes[i].x += (sway + gust + flakes[i].vx) * dt
            flakes[i].y += flakes[i].vy * flurrySpeed * dt
            flakes[i].spin += (flakes[i].spinRate + windX * 2.2) * dt

            // Wrap seamlessly
            if flakes[i].y > 1.06 {
                flakes[i].y = -0.05
                flakes[i].x = (flakes[i].x + 0.37).truncatingRemainder(dividingBy: 1.0)
            }
            if flakes[i].x < -0.06 { flakes[i].x += 1.12 }
            if flakes[i].x > 1.06  { flakes[i].x -= 1.12 }
        }

        // Step sparks
        var writeIdx = 0
        for readIdx in 0..<sparks.count {
            var s = sparks[readIdx]
            s.px = s.x
            s.py = s.y
            s.vx *= exp(-dt * 1.6)
            s.vy *= exp(-dt * 1.3)
            s.vy += s.gravity * dt
            s.x += s.vx * dt
            s.y += s.vy * dt
            s.life -= s.decay * dt
            if s.life > 0 {
                sparks[writeIdx] = s
                writeIdx += 1
            }
        }
        if writeIdx < sparks.count {
            sparks.removeSubrange(writeIdx..<sparks.count)
        }

        // Decay flashes
        var fWrite = 0
        for fRead in 0..<flashes.count {
            var f = flashes[fRead]
            f.life -= dt * 0.95
            if f.life > 0 {
                flashes[fWrite] = f
                fWrite += 1
            }
        }
        if fWrite < flashes.count {
            flashes.removeSubrange(fWrite..<flashes.count)
        }
    }
}

// MARK: - Show Controller

final class ChristmasShowController: ObservableObject {
    let engine = ChristmasShowEngine()
    let spin = ChristmasOrnamentSpin()
    let swing = ChristmasOrnamentSwing()
    let haptics = ChristmasHaptics()

    /// Relative epoch so Canvas trig operates on small numbers.
    let epoch = Date()
    @Published var ornamentFrame: CGRect = .zero
    @Published var messageRisen = false

    private var lastShowAt: Date?
    private var flourishWork: DispatchWorkItem?

    init() {
        engine.onBurst = { [weak self] strength in
            self?.haptics.burst(strength: strength)
        }
    }

    func beginShow(force: Bool = false) {
        let now = Date()
        guard force || ChristmasEasterEgg.shouldRestartShow(lastShownAt: lastShowAt, now: now) else {
            return
        }
        lastShowAt = now
        messageRisen = false
        flourishWork?.cancel()

        let relNow = now.timeIntervalSince(epoch)
        engine.finale(startingIn: 1.4, now: relNow)
        swing.shove(impulse: 28, at: relNow)
        spin.release(velocity: 2.8, at: relNow)

        DispatchQueue.main.async { [weak self] in
            self?.messageRisen = true
        }

        let work = DispatchWorkItem { [weak self] in
            self?.haptics.flourish()
        }
        flourishWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.6, execute: work)
    }

    func triggerManualFinale() {
        let relNow = Date().timeIntervalSince(epoch)
        haptics.burst(strength: 0.75)
        engine.finale(startingIn: 0.08, now: relNow)
        engine.applyWindImpulse(0.45)
        swing.shove(impulse: 36, at: relNow)
        spin.release(velocity: 5.8, at: relNow)
    }

    func suspend() {
        haptics.stopSpin()
    }
}

// MARK: - PreferenceKey (guarded against sibling default overwrites)

struct ChristmasOrnamentFrameKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let next = nextValue()
        if next != defaultValue { value = next }
    }
}

// MARK: - Shared Glint Helper

private func drawChristmasGlint(
    in ctx: inout GraphicsContext,
    at point: CGPoint,
    radius: CGFloat,
    alpha: Double,
    color: XRGB = xChampagne,
    streak: Bool = true
) {
    guard alpha > 0.02 else { return }
    let a = min(1.0, alpha)
    let rect = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
    ctx.fill(
        Path(ellipseIn: rect),
        with: .radialGradient(
            Gradient(colors: [
                Color.white.opacity(a),
                color.color(a * 0.65),
                color.color(0)
            ]),
            center: point,
            startRadius: 0,
            endRadius: radius
        )
    )
    if streak && a > 0.35 {
        let hLen = radius * 1.7
        var hPath = Path()
        hPath.move(to: CGPoint(x: point.x - hLen, y: point.y))
        hPath.addLine(to: CGPoint(x: point.x + hLen, y: point.y))
        ctx.stroke(
            hPath,
            with: .linearGradient(
                Gradient(colors: [Color.white.opacity(0), xChampagne.color(a * 0.72), Color.white.opacity(0)]),
                startPoint: CGPoint(x: point.x - hLen, y: point.y),
                endPoint: CGPoint(x: point.x + hLen, y: point.y)
            ),
            lineWidth: 1.3
        )
        let vLen = radius * 0.85
        var vPath = Path()
        vPath.move(to: CGPoint(x: point.x, y: point.y - vLen))
        vPath.addLine(to: CGPoint(x: point.x, y: point.y + vLen))
        ctx.stroke(
            vPath,
            with: .linearGradient(
                Gradient(colors: [Color.white.opacity(0), xChampagne.color(a * 0.45), Color.white.opacity(0)]),
                startPoint: CGPoint(x: point.x, y: point.y - vLen),
                endPoint: CGPoint(x: point.x, y: point.y + vLen)
            ),
            lineWidth: 1.1
        )
    }
}

private func drawFrostCrystal(
    in ctx: inout GraphicsContext,
    at point: CGPoint,
    radius: CGFloat,
    angle: Double,
    opacity: Double
) {
    // Soft icy halo behind the crystal
    let haloR = radius * 2.1
    let haloRect = CGRect(x: point.x - haloR, y: point.y - haloR, width: haloR * 2, height: haloR * 2)
    ctx.fill(
        Path(ellipseIn: haloRect),
        with: .radialGradient(
            Gradient(colors: [xFrost.color(opacity * 0.35), .clear]),
            center: point, startRadius: 0, endRadius: haloR
        )
    )

    // Six delicate crystalline arms with tiny side chevrons
    var path = Path()
    for spoke in 0..<6 {
        let a = angle + Double(spoke) * (.pi / 3.0)
        let ca = cos(a), sa = sin(a)
        let tip = CGPoint(x: point.x + CGFloat(ca) * radius, y: point.y + CGFloat(sa) * radius)
        path.move(to: point)
        path.addLine(to: tip)

        let branchStart = CGPoint(x: point.x + CGFloat(ca) * radius * 0.56,
                                  y: point.y + CGFloat(sa) * radius * 0.56)
        let bLen = radius * 0.34
        for sign in [-1.0, 1.0] {
            let ba = a + sign * 0.72
            path.move(to: branchStart)
            path.addLine(to: CGPoint(x: branchStart.x + CGFloat(cos(ba)) * bLen,
                                     y: branchStart.y + CGFloat(sin(ba)) * bLen))
        }
    }
    ctx.stroke(path, with: .color(Color.white.opacity(opacity * 0.9)), lineWidth: max(0.7, radius * 0.14))
}

// MARK: - Sky Layer (behind Home content — owns the per-frame clock)

struct ChristmasSkyView: View {
    @ObservedObject var controller: ChristmasShowController

    private let causticSpots: [(lon: Double, ny: Double, radius: CGFloat, isRuby: Bool)] = {
        (0..<14).map { i in
            let lon = (Double(i) / 14.0) * .pi * 2
            let ny = 0.14 + Double((i * 37) % 72) / 100.0
            let radius = CGFloat(14 + (i % 4) * 7)
            return (lon, ny, radius, i % 3 == 0)
        }
    }()

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                let now = timeline.date.timeIntervalSince(controller.epoch)
                // Single physics owner: step once per frame here
                controller.spin.step(to: now)
                controller.swing.step(to: now)
                controller.engine.step(to: now, in: size)
                controller.haptics.updateSpin(speed: controller.spin.omega)

                let angle = controller.spin.angle
                let flashBoost = controller.engine.flashes.reduce(0.0) { $0 + $1.life * 0.42 }
                let boost = min(1.2, controller.engine.flurryBoost * 0.5 + flashBoost)

                // 1. Ruby-noir festive backdrop
                ctx.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .linearGradient(
                        Gradient(colors: [
                            Color(.sRGB, red: 0.095, green: 0.025, blue: 0.045, opacity: 1),
                            Color(.sRGB, red: 0.045, green: 0.032, blue: 0.040, opacity: 1),
                            Color(.sRGB, red: 0.032, green: 0.032, blue: 0.040, opacity: 1)
                        ]),
                        startPoint: .zero,
                        endPoint: CGPoint(x: 0, y: size.height)
                    )
                )

                // 2. Wandering ruby & champagne-gold caustic room light spots
                var additive = ctx
                additive.blendMode = .plusLighter
                for s in causticSpots {
                    let sx = CGFloat(sin(angle * 0.85 + s.lon) * 0.48 + 0.5) * size.width
                    let sy = CGFloat(s.ny) * size.height + CGFloat(cos(angle * 0.6 + s.lon) * 18)
                    let rect = CGRect(x: sx - s.radius, y: sy - s.radius, width: s.radius * 2, height: s.radius * 2)
                    let col = s.isRuby ? xRuby : xGold
                    let op = (s.isRuby ? 0.14 : 0.16) + boost * 0.11
                    additive.fill(
                        Path(ellipseIn: rect),
                        with: .radialGradient(
                            Gradient(colors: [col.color(op), col.color(0)]),
                            center: CGPoint(x: sx, y: sy),
                            startRadius: 0,
                            endRadius: s.radius
                        )
                    )
                }

                // 3. Floor beams below the ornament (brighten with live bursts)
                let frame = controller.ornamentFrame
                let cx = frame == .zero ? size.width / 2 : frame.midX
                let cy = frame == .zero ? size.height * 0.42 : frame.midY
                let r  = frame == .zero ? min(size.width, size.height) * 0.28 : min(frame.width, frame.height) * 0.36
                let beamY = cy + r * 1.15
                let beamR = r * 1.1
                let leftCenter = CGPoint(x: cx - r * 0.55, y: beamY)
                let rightCenter = CGPoint(x: cx + r * 0.55, y: beamY + r * 0.12)

                additive.fill(
                    Path(ellipseIn: CGRect(x: leftCenter.x - beamR, y: leftCenter.y - beamR, width: beamR * 2, height: beamR * 2)),
                    with: .radialGradient(
                        Gradient(colors: [xRuby.color(0.24 + boost * 0.22), xRuby.color(0)]),
                        center: leftCenter, startRadius: 0, endRadius: beamR
                    )
                )
                additive.fill(
                    Path(ellipseIn: CGRect(x: rightCenter.x - beamR, y: rightCenter.y - beamR, width: beamR * 2, height: beamR * 2)),
                    with: .radialGradient(
                        Gradient(colors: [xGold.color(0.22 + boost * 0.22), xGold.color(0)]),
                        center: rightCenter, startRadius: 0, endRadius: beamR
                    )
                )

                // 4. Hanging gold chain tilted to the swung ornament
                let swingX = CGFloat(controller.swing.offset)
                let riseY = CGFloat(controller.swing.rise(wireLength: Double(cy - r)))
                let topAnchor = CGPoint(x: cx, y: 0)
                let capAnchor = CGPoint(x: cx + swingX, y: cy - r - 19 - riseY)
                var chain = Path()
                chain.move(to: topAnchor)
                chain.addLine(to: capAnchor)
                ctx.stroke(
                    chain,
                    with: .linearGradient(
                        Gradient(colors: [xGold.color(0.18), xChampagne.color(0.88)]),
                        startPoint: topAnchor,
                        endPoint: capAnchor
                    ),
                    lineWidth: 1.6
                )

                // 5. Snow layers 0, 1, 2 (far mist, mid luminous, 6-spoke frost crystals)
                for f in controller.engine.flakes {
                    guard f.layer != .foregroundBokeh else { continue }
                    let px = CGFloat(f.x) * size.width
                    let py = CGFloat(f.y) * size.height
                    let pt = CGPoint(x: px, y: py)
                    let rad = CGFloat(f.radius)

                    switch f.layer {
                    case .far:
                        let rect = CGRect(x: px - rad, y: py - rad, width: rad * 2, height: rad * 2)
                        ctx.fill(Path(ellipseIn: rect), with: .color(xFrost.color(f.opacity)))
                    case .mid:
                        let haloR = rad * 2.4
                        let halo = CGRect(x: px - haloR, y: py - haloR, width: haloR * 2, height: haloR * 2)
                        ctx.fill(
                            Path(ellipseIn: halo),
                            with: .radialGradient(
                                Gradient(colors: [xFrost.color(f.opacity * 0.55), .clear]),
                                center: pt, startRadius: 0, endRadius: haloR
                            )
                        )
                        let core = CGRect(x: px - rad, y: py - rad, width: rad * 2, height: rad * 2)
                        ctx.fill(Path(ellipseIn: core), with: .color(Color.white.opacity(f.opacity)))
                    case .crystal:
                        drawFrostCrystal(in: &ctx, at: pt, radius: rad, angle: f.spin, opacity: f.opacity)
                    case .foregroundBokeh:
                        break
                    }
                }

                // 6. Champagne-gold & ruby starbursts
                for s in controller.engine.sparks {
                    let a = max(0, min(1, s.life))
                    var trail = Path()
                    trail.move(to: CGPoint(x: s.px, y: s.py))
                    trail.addLine(to: CGPoint(x: s.x, y: s.y))
                    additive.stroke(
                        trail,
                        with: .color(s.color.color(a)),
                        style: StrokeStyle(lineWidth: CGFloat(s.radius * (0.65 + 0.45 * a)), lineCap: .round)
                    )
                    let headR = CGFloat(s.radius * 0.7)
                    additive.fill(
                        Path(ellipseIn: CGRect(x: s.x - Double(headR), y: s.y - Double(headR),
                                               width: Double(headR * 2), height: Double(headR * 2))),
                        with: .color(Color.white.opacity(a))
                    )
                }
            }
        }
        .background(
            LinearGradient(
                colors: [
                    Color(.sRGB, red: 0.095, green: 0.025, blue: 0.045, opacity: 1),
                    Color(.sRGB, red: 0.045, green: 0.032, blue: 0.040, opacity: 1),
                    Color(.sRGB, red: 0.032, green: 0.032, blue: 0.040, opacity: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        )
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Foreground Light Spill & Bokeh Snow (in front of cards, clipped OUT of sphere)

struct ChristmasLightSpillView: View {
    @ObservedObject var controller: ChristmasShowController

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                let now = timeline.date.timeIntervalSince(controller.epoch)
                let frame = controller.ornamentFrame
                let cx = frame == .zero ? size.width / 2 : frame.midX
                let cy = frame == .zero ? size.height * 0.42 : frame.midY
                let r  = frame == .zero ? min(size.width, size.height) * 0.28 : min(frame.width, frame.height) * 0.36
                let swingX = CGFloat(controller.swing.offset)
                let riseY = CGFloat(controller.swing.rise(wireLength: Double(cy - r)))
                let sphereCenter = CGPoint(x: cx + swingX, y: cy - riseY)

                // Clip OUT the ornament sphere itself so additive bloom & bokeh
                // never wash out the jewel-deep ruby glass (AGENTS.md pitfall)
                let sphereRect = CGRect(x: sphereCenter.x - r, y: sphereCenter.y - r,
                                        width: r * 2, height: r * 2)
                ctx.clip(to: Path(ellipseIn: sphereRect), options: .inverse)

                let flashBoost = controller.engine.flashes.reduce(0.0) { $0 + $1.life * 0.35 }
                let boost = min(1.0, controller.engine.flurryBoost * 0.45 + flashBoost)

                var additive = ctx
                additive.blendMode = .plusLighter

                // Warm golden-ruby aura bloom around the ornament
                let auraR = r * 1.52
                let auraRect = CGRect(x: sphereCenter.x - auraR, y: sphereCenter.y - auraR,
                                      width: auraR * 2, height: auraR * 2)
                additive.fill(
                    Path(ellipseIn: auraRect),
                    with: .radialGradient(
                        Gradient(colors: [
                            xGold.color(0.24 + boost * 0.18),
                            xRuby.color(0.12 + boost * 0.10),
                            .clear
                        ]),
                        center: sphereCenter,
                        startRadius: r * 0.88,
                        endRadius: auraR
                    )
                )

                // Foreground soft bokeh snow orbs + twinkling champagne gold dust
                for f in controller.engine.flakes where f.layer == .foregroundBokeh {
                    let px = CGFloat(f.x) * size.width
                    let py = CGFloat(f.y) * size.height
                    let pt = CGPoint(x: px, y: py)
                    let rad = CGFloat(f.radius)

                    if f.isGoldDust {
                        let tw = 0.35 + 0.65 * (0.5 + 0.5 * sin(now * 3.1 + f.phase))
                        let rect = CGRect(x: px - rad, y: py - rad, width: rad * 2, height: rad * 2)
                        additive.fill(Path(ellipseIn: rect), with: .color(xChampagne.color(f.opacity * tw)))
                    } else {
                        // Soft out-of-focus foreground snow bokeh catching warm holiday light
                        let distToBauble = hypot(px - sphereCenter.x, py - sphereCenter.y)
                        let warmth = max(0, 1.0 - Double(distToBauble / (r * 2.4)))
                        let tint = warmth > 0.35 ? xChampagne : xFrost
                        let rect = CGRect(x: px - rad, y: py - rad, width: rad * 2, height: rad * 2)
                        additive.fill(
                            Path(ellipseIn: rect),
                            with: .radialGradient(
                                Gradient(colors: [
                                    Color.white.opacity(f.opacity * 0.75),
                                    tint.color(f.opacity * 0.52),
                                    tint.color(0)
                                ]),
                                center: pt,
                                startRadius: 0,
                                endRadius: rad
                            )
                        )
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Option A: Royal Gilded Ruby Ornament START Button

struct ChristmasOrnamentStartButton: View {
    let side: CGFloat
    @ObservedObject var controller: ChristmasShowController
    let onStart: () -> Void

    @State private var lastDragX: CGFloat?
    @State private var lastDragTime: Double?
    @State private var dragVelocity: Double = 0
    @State private var isPressed = false

    var body: some View {
        let radius = side * 0.36

        ZStack {
            TimelineView(.animation) { timeline in
                Canvas { ctx, size in
                    let now = timeline.date.timeIntervalSince(controller.epoch)
                    let r = min(size.width, size.height) * 0.36
                    let swingX = CGFloat(controller.swing.offset)
                    let wireLen = max(120, Double(controller.ornamentFrame.midY - r))
                    let riseY = CGFloat(controller.swing.rise(wireLength: wireLen))
                    let center = CGPoint(x: size.width / 2 + swingX, y: size.height / 2 - riseY)

                    drawOrnateCrown(in: &ctx, cx: center.x, topY: center.y - r, r: r)
                    drawRubyOrnament(in: &ctx, center: center, r: r, now: now)
                }
            }

            // Crisp START label tracks the ornament sway
            TimelineView(.animation) { _ in
                let swingX = CGFloat(controller.swing.offset)
                let wireLen = max(120, Double(controller.ornamentFrame.midY - radius))
                let riseY = CGFloat(controller.swing.rise(wireLength: wireLen))
                Text("START")
                    .font(.system(size: max(22, side * 0.12), weight: .black, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.82), radius: 12)
                    .offset(x: swingX, y: -riseY)
            }
        }
        .frame(width: side, height: side)
        .scaleEffect(isPressed ? 0.96 : 1.0)
        .animation(.easeOut(duration: 0.14), value: isPressed)
        .contentShape(Circle().size(width: radius * 2.2, height: radius * 2.2).offset(x: (side - radius * 2.2) / 2, y: (side - radius * 2.2) / 2))
        .onTapGesture {
            onStart()
        }
        .onLongPressGesture(minimumDuration: 0.7, maximumDistance: 24, pressing: { pressing in
            isPressed = pressing
        }, perform: {
            controller.triggerManualFinale()
        })
        .highPriorityGesture(
            DragGesture(minimumDistance: 8)
                .onChanged { value in
                    let now = Date().timeIntervalSince(controller.epoch)
                    if let prevX = lastDragX, let prevT = lastDragTime {
                        let dx = value.location.x - prevX
                        let dt = max(0.004, now - prevT)
                        let dAngle = Double(dx) / Double(max(40, radius))
                        controller.spin.drag(deltaAngle: dAngle, at: now)
                        dragVelocity = dAngle / dt
                        controller.swing.shove(impulse: Double(dx) * 0.45, at: now)
                        controller.engine.applyWindImpulse(Double(dx) * 0.0045)
                    } else {
                        controller.spin.grab(at: now)
                    }
                    lastDragX = value.location.x
                    lastDragTime = now
                }
                .onEnded { value in
                    let now = Date().timeIntervalSince(controller.epoch)
                    let flickVel = dragVelocity
                    controller.spin.release(velocity: flickVel, at: now)
                    controller.swing.shove(impulse: flickVel * 6.5, at: now)
                    controller.engine.applyWindImpulse(flickVel * 0.08)
                    lastDragX = nil
                    lastDragTime = nil
                    dragVelocity = 0
                }
        )
        .accessibilityLabel("Start workout")
        .accessibilityAddTraits(.isButton)
    }

    private func drawOrnateCrown(in ctx: inout GraphicsContext, cx: CGFloat, topY: CGFloat, r: CGFloat) {
        // Eyelet ring
        let eyelet = CGRect(x: cx - 5.5, y: topY - 19, width: 11, height: 11)
        ctx.stroke(Path(ellipseIn: eyelet), with: .color(xChampagne.color(0.95)), lineWidth: 2.2)

        // Scalloped gold finial cap
        let capW = max(28, r * 0.36)
        let capH: CGFloat = 14
        let capRect = CGRect(x: cx - capW / 2, y: topY - 10, width: capW, height: capH)
        ctx.fill(
            Path(roundedRect: capRect, cornerRadius: 3.5),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: Color(.sRGB, red: 0.48, green: 0.33, blue: 0.08, opacity: 1), location: 0.0),
                    .init(color: xGold.color(1), location: 0.28),
                    .init(color: xChampagne.color(1), location: 0.52),
                    .init(color: Color(.sRGB, red: 0.82, green: 0.61, blue: 0.22, opacity: 1), location: 0.78),
                    .init(color: Color(.sRGB, red: 0.36, green: 0.24, blue: 0.05, opacity: 1), location: 1.0)
                ]),
                startPoint: CGPoint(x: capRect.minX, y: capRect.midY),
                endPoint: CGPoint(x: capRect.maxX, y: capRect.midY)
            )
        )

        // Decorative scallops along bottom edge of crown cap
        for i in -2...2 {
            let sx = cx + CGFloat(i) * (capW * 0.19)
            let scallop = CGRect(x: sx - 3, y: topY + 1, width: 6, height: 6)
            ctx.fill(Path(ellipseIn: scallop), with: .color(xChampagne.color(0.92)))
        }
    }

    private func drawRubyOrnament(in ctx: inout GraphicsContext, center: CGPoint, r: CGFloat, now: Double) {
        let angle = controller.spin.angle
        let speed = abs(controller.spin.omega)
        let smear = max(0.0, min(1.0, (speed - 1.6) / 6.0))
        let flashBoost = controller.engine.flashes.reduce(0.0) { $0 + $1.life * 0.5 }
        let sphereRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)

        // Collect brightest diamond glints to bloom cleanly on top of the sphere
        var brightGlints: [(CGPoint, Double)] = []

        ctx.drawLayer { layer in
            layer.clip(to: Path(ellipseIn: sphereRect))

            // Deep jewel-cut ruby velvet glass gradient
            let highlightOrigin = CGPoint(x: center.x - r * 0.30, y: center.y - r * 0.34)
            layer.fill(
                Path(ellipseIn: sphereRect),
                with: .radialGradient(
                    Gradient(stops: [
                        .init(color: Color(.sRGB, red: 1.00, green: 0.31, blue: 0.44, opacity: 1), location: 0.0),
                        .init(color: Color(.sRGB, red: 0.68, green: 0.07, blue: 0.18, opacity: 1), location: 0.36),
                        .init(color: Color(.sRGB, red: 0.30, green: 0.03, blue: 0.08, opacity: 1), location: 0.76),
                        .init(color: Color(.sRGB, red: 0.09, green: 0.01, blue: 0.03, opacity: 1), location: 1.0)
                    ]),
                    center: highlightOrigin,
                    startRadius: r * 0.05,
                    endRadius: r * 1.12
                )
            )

            // Subtle warm gold wash from live bursts
            if flashBoost > 0.02 {
                layer.fill(
                    Path(ellipseIn: sphereRect),
                    with: .radialGradient(
                        Gradient(colors: [xGold.color(min(0.28, flashBoost * 0.24)), .clear]),
                        center: CGPoint(x: center.x + r * 0.2, y: center.y - r * 0.25),
                        startRadius: 0,
                        endRadius: r
                    )
                )
            }

            // 8 rotating 3D gold filigree ribs & diamond-pave studs
            let ribCount = 8
            for i in 0..<ribCount {
                let lon = angle + (Double(i) / Double(ribCount)) * .pi * 2
                let cosL = cos(lon)
                let sinL = sin(lon)
                if cosL < -0.12 { continue }
                let vis = max(0, cosL)
                let ribAlpha = vis * (0.78 - smear * 0.35)

                // Longitude meridian rib
                var rib = Path()
                let steps = 20
                for step in 0...steps {
                    let lat = (Double(step) / Double(steps) - 0.5) * .pi
                    let px = center.x + CGFloat(sinL * cos(lat)) * r
                    let py = center.y + CGFloat(sin(lat)) * r
                    if step == 0 { rib.move(to: CGPoint(x: px, y: py)) }
                    else { rib.addLine(to: CGPoint(x: px, y: py)) }
                }
                layer.stroke(
                    rib,
                    with: .color(xGold.color(ribAlpha)),
                    lineWidth: CGFloat(1.6 + vis * 1.4)
                )

                // Diamond-pave studs along each rib
                for row in -2...2 {
                    let lat = Double(row) * 0.36
                    let z = cosL * cos(lat)
                    if z < 0.14 { continue }
                    let px = center.x + CGFloat(sinL * cos(lat)) * r * 0.97
                    let py = center.y + CGFloat(sin(lat)) * r * 0.97
                    let studPt = CGPoint(x: px, y: py)

                    // Physical specular reflection against warm room lights + live bursts
                    let cone = 11.0 - smear * 5.0
                    let spec1 = pow(max(0, cos(lon + 0.48) * cos(lat + 0.28)), cone)
                    let spec2 = pow(max(0, cos(lon - 0.62) * cos(lat - 0.22)), cone)
                    let spec = max(spec1, spec2 * 0.85) + flashBoost * 0.28 * z

                    let studR = CGFloat(1.8 + z * 1.0)
                    layer.fill(
                        Path(ellipseIn: CGRect(x: px - studR, y: py - studR, width: studR * 2, height: studR * 2)),
                        with: .color(xChampagne.color(0.45 + 0.55 * z))
                    )
                    if spec > 0.22 {
                        brightGlints.append((studPt, min(1.0, spec)))
                    }
                }
            }

            // Equator gold filigree band
            var eq = Path()
            eq.move(to: CGPoint(x: center.x - r, y: center.y))
            eq.addQuadCurve(
                to: CGPoint(x: center.x + r, y: center.y),
                control: CGPoint(x: center.x, y: center.y + r * 0.16)
            )
            layer.stroke(eq, with: .color(xChampagne.color(0.55)), lineWidth: 2.6)

            // Glossy curved glass specular crescent top-left
            var glassArc = Path()
            glassArc.addArc(
                center: center,
                radius: r * 0.86,
                startAngle: .radians(.pi * 1.07),
                endAngle: .radians(.pi * 1.44),
                clockwise: false
            )
            layer.stroke(
                glassArc,
                with: .linearGradient(
                    Gradient(colors: [Color.white.opacity(0.42), Color.white.opacity(0.05)]),
                    startPoint: CGPoint(x: center.x - r * 0.75, y: center.y - r * 0.65),
                    endPoint: CGPoint(x: center.x - r * 0.1, y: center.y - r * 0.82)
                ),
                style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
            )
        }

        // Gold bevel rim
        ctx.stroke(
            Path(ellipseIn: sphereRect),
            with: .linearGradient(
                Gradient(colors: [xChampagne.color(0.82), xGold.color(0.65), xRuby.color(0.55)]),
                startPoint: CGPoint(x: sphereRect.minX, y: sphereRect.minY),
                endPoint: CGPoint(x: sphereRect.maxX, y: sphereRect.maxY)
            ),
            lineWidth: 2.0
        )

        // Draw brightest diamond-pave glints (with motion-smear copies when spun fast)
        for (pt, strength) in brightGlints.prefix(12) {
            let rad = CGFloat(10 + strength * 14)
            if smear > 0.15 {
                let dx = CGFloat(smear * 7.5)
                drawChristmasGlint(in: &ctx, at: CGPoint(x: pt.x - dx, y: pt.y), radius: rad * 0.8, alpha: strength * 0.4, streak: false)
                drawChristmasGlint(in: &ctx, at: pt, radius: rad, alpha: strength * 0.85, streak: strength > 0.5)
                drawChristmasGlint(in: &ctx, at: CGPoint(x: pt.x + dx, y: pt.y), radius: rad * 0.8, alpha: strength * 0.4, streak: false)
            } else {
                drawChristmasGlint(in: &ctx, at: pt, radius: rad, alpha: strength, streak: strength > 0.45)
            }
        }
    }
}

// MARK: - Rising Greeting

struct ChristmasMessageView: View {
    @ObservedObject var controller: ChristmasShowController

    var body: some View {
        let risen = controller.messageRisen
        GeometryReader { geo in
            Text("Merry Christmas ✨")
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .foregroundStyle(xChampagne.color(1))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .shadow(color: xGold.color(0.65), radius: 14)
                .scaleEffect(risen ? 1 : 0.3)
                .position(
                    x: geo.size.width / 2,
                    y: risen ? parkedY(in: geo.size) : geo.size.height * 0.9
                )
                .animation(.timingCurve(0.22, 1, 0.36, 1, duration: 4.0).delay(0.8), value: risen)
                .opacity(risen ? 1 : 0)
                .animation(.easeIn(duration: 0.6).delay(0.8), value: risen)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Parks cleanly above the ornate gold finial cap & eyelet with breathing room.
    private func parkedY(in size: CGSize) -> CGFloat {
        let frame = controller.ornamentFrame
        guard frame != .zero else { return size.height * 0.15 }
        let r = min(frame.width, frame.height) * 0.36
        return max(frame.midY - r - 56, size.height * 0.10)
    }
}

// MARK: - Morning Nudge Notification

extension ChristmasEasterEgg {
    /// Yearly repeating 06:00 local notification on 24 December, sitting outside
    /// the workout-reminder families (same rule as `BirthdayEasterEgg.scheduleMorningNudges`).
    /// Never requests permission — callers must already have `.granted`.
    static func scheduleMorningNudge() {
        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = "Merry Christmas! ✨"
        content.body = "Open N4x4 — there's a festive surprise waiting for you."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: nudgeIdentifier,
            content: content,
            trigger: UNCalendarNotificationTrigger(
                dateMatching: nudgeComponents(),
                repeats: true
            )
        )
        center.add(request) { error in
            if let error {
                print("Christmas nudge (24 Dec) failed: \(error.localizedDescription)")
            }
        }
    }
}
