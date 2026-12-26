import SwiftUI

final class OnboardingFlowViewModel: ObservableObject {
    enum Step: Int, CaseIterable {
        case welcome
        case basics
        case modality
        case experience
        case age
        case reminderDay
        case audioMode
        case notifications
        case health
        case vo2Goal
        case heartRate
        case launch

        var title: String {
            switch self {
            case .welcome: return "Welcome to N4x4"
            case .basics: return "How it works"
            case .modality: return "Choose your exercise"
            case .experience: return "Set your starting plan"
            case .age: return "Set your heart rate zones"
            case .vo2Goal: return "Set your VO₂ max goal"
            case .reminderDay: return "Pick your training days"
            case .audioMode: return "How should we guide you?"
            case .notifications: return "Stay consistent"
            case .health: return "Track your progress"
            case .heartRate: return "See your heart rate live"
            case .launch: return "You're ready"
            }
        }
    }

    @Published var currentStep: Step = .welcome
    /// Saving training days already asked for notification permission, so the
    /// standalone notifications step would only ask the same question again.
    @Published var notificationsHandled = false
    /// A VO₂ max goal is a line on the Health trend: pointless without Health.
    @Published var healthConnected = false

    var steps: [Step] {
        Step.allCases.filter { step in
            switch step {
            case .notifications: return !notificationsHandled
            case .vo2Goal: return healthConnected
            default: return true
            }
        }
    }

    var progressText: String {
        "\((steps.firstIndex(of: currentStep) ?? 0) + 1) of \(steps.count)"
    }

    func next() {
        guard let nextStep = steps.first(where: { $0.rawValue > currentStep.rawValue }) else { return }
        currentStep = nextStep
    }

    func back() {
        guard let previousStep = steps.last(where: { $0.rawValue < currentStep.rawValue }) else { return }
        currentStep = previousStep
    }

    func go(to step: Step) {
        currentStep = step
    }

    var isLastStep: Bool { currentStep == .launch }
}

/// Starting point offered during onboarding. The protocol is always 4 × 4 min;
/// only the number of rounds changes, matching the Guide's build-up advice.
enum StartingExperience: CaseIterable, Identifiable {
    case new, some, experienced

    var id: Self { self }
    var intervals: Int {
        switch self {
        case .new: return 2
        case .some: return 3
        case .experienced: return 4
        }
    }
    var title: String {
        switch self {
        case .new: return "New to intervals"
        case .some: return "Some interval training"
        case .experienced: return "Comfortable with hard intervals"
        }
    }
    var icon: String {
        switch self {
        case .new: return "figure.walk"
        case .some: return "figure.run"
        case .experienced: return "bolt.fill"
        }
    }
}

struct ContentView: View {
    @AppStorage(AppAppearance.storageKey) private var appearanceRaw = ""
    @StateObject var viewModel = TimerViewModel()
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var calendarDayTick = 0

    /// Flip to false to fall back to the legacy single-screen `TimerView`.
    /// The redesign lives entirely in HomeWorkoutRedesign.swift, so rollback is
    /// this one line plus (optionally) deleting that file.
    private let useRedesignedUI = true

    @ViewBuilder private var root: some View {
        if useRedesignedUI {
            RedesignRootView(viewModel: viewModel)
        } else {
            TimerView(viewModel: viewModel)
        }
    }

    var body: some View {
        let _ = calendarDayTick
        root
            .environment(\.appAppearance, AppAppearance(storedValue: appearanceRaw))
            .onReceive(NotificationCenter.default.publisher(
                for: UIApplication.significantTimeChangeNotification)) { _ in
                calendarDayTick += 1
            }
            .fullScreenCover(isPresented: .constant(!hasCompletedOnboarding)) {
                OnboardingView(
                    timerViewModel: viewModel,
                    onComplete: { hasCompletedOnboarding = true },
                    onStartWorkout: {
                        hasCompletedOnboarding = true
                        viewModel.reset()
                        viewModel.startTimer()
                    }
                )
            }
    }
}

private struct OnboardingView: View {
    @ObservedObject var timerViewModel: TimerViewModel
    @StateObject private var flow = OnboardingFlowViewModel()
    @State private var isRequestingNotificationPermission = false
    @State private var experience: StartingExperience?
    @Environment(\.dismiss) private var dismiss

    let onComplete: () -> Void
    let onStartWorkout: () -> Void

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.black, Color.blue.opacity(0.7), Color.orange.opacity(0.45)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: 24) {
                        HStack {
                            if flow.currentStep != .welcome && !flow.isLastStep {
                                Button(action: { flow.back() }) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "chevron.left")
                                            .font(.system(size: 13, weight: .semibold))
                                        Text("Back")
                                            .font(.subheadline.weight(.semibold))
                                    }
                                    .foregroundStyle(.white.opacity(0.8))
                                }
                            } else {
                                Color.clear.frame(width: 50, height: 20)
                            }

                            Spacer()

                            Text(flow.progressText)
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.8))
                        }

                        Spacer(minLength: 0)

                        Group {
                            switch flow.currentStep {
                            case .welcome:
                                welcomeCard
                            case .basics:
                                basicsCard
                            case .modality:
                                modalityCard
                            case .experience:
                                experienceCard
                            case .age:
                                ageCard
                            case .audioMode:
                                audioModeCard
                            case .notifications:
                                permissionCard(
                                    icon: "bell.badge.fill",
                                    title: "Get interval cues + comeback reminders",
                                    body: "We'll alert you when each interval changes and can send gentle reminder nudges so momentum never fades.",
                                    primaryTitle: "Enable Notifications",
                                    secondaryTitle: "Skip",
                                    primaryAction: requestNotifications,
                                    secondaryAction: flow.next
                                )
                            case .reminderDay:
                                reminderDayCard
                            case .health:
                                permissionCard(
                                    icon: "heart.text.square.fill",
                                    title: "Connect to Apple Health",
                                    body: "Automatically save your N4x4 workouts to Apple Health and track your VO₂ max over time. Great for seeing your cardio fitness gains.",
                                    primaryTitle: "Connect & Log Workouts",
                                    secondaryTitle: "Skip",
                                    primaryAction: requestHealth,
                                    secondaryAction: flow.next
                                )
                            case .vo2Goal:
                                vo2GoalCard
                            case .heartRate:
                                heartRateSourceCard
                            case .launch:
                                permissionCard(
                                    icon: "bolt.heart.fill",
                                    title: "Let's crush workout #1",
                                    body: "Everything's ready. Start your first guided interval session now.",
                                    primaryTitle: "Start First Workout",
                                    secondaryTitle: "Go to Home",
                                    primaryAction: {
                                        onStartWorkout()
                                        dismiss()
                                    },
                                    secondaryAction: {
                                        onComplete()
                                        dismiss()
                                    }
                                )
                            }
                        }

                        Spacer(minLength: 0)

                    }
                    .padding(24)
                    .frame(minHeight: geometry.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
                // Each step starts at its top instead of inheriting the last
                // step's scroll offset.
                .id(flow.currentStep)
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: flow.currentStep)
        .onAppear { flow.healthConnected = timerViewModel.healthKitEnabled }
    }

    private func onboardingCard(icon: String, title: String, subtitle: String) -> some View {
        VStack(spacing: 18) {
            Image(systemName: icon)
                .font(.system(size: 42, weight: .bold))
                .foregroundStyle(.white)
                .padding(16)
                .background(Circle().fill(Color.white.opacity(0.16)))

            Text(title)
                .font(.system(.title, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)

            Text(subtitle)
                .font(.title3)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 8)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.58), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var experienceCard: some View {
        VStack(spacing: 18) {
            Image(systemName: "chart.bar.fill")
                .font(.system(size: 38, weight: .bold))
                .foregroundStyle(.white)
                .padding(16)
                .background(Circle().fill(Color.white.opacity(0.16)))

            Text("Where are you starting?")
                .font(.system(.title, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            Text("We'll set your number of rounds. Build up to four over several weeks, and change it anytime in Settings.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.9))
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 10) {
                ForEach(StartingExperience.allCases) { option in
                    let isSelected = experience == option
                    Button { experience = option } label: {
                        HStack(spacing: 14) {
                            Image(systemName: option.icon)
                                .font(.title3)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(option.title).font(.headline)
                                Text("\(option.intervals) rounds · about \(timerViewModel.plannedMinutes(intervals: option.intervals)) min")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.75))
                            }
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        }
                        .foregroundStyle(.white)
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.white.opacity(isSelected ? 0.22 : 0.08)))
                    }
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }

            VStack(spacing: 12) {
                Button("Continue") {
                    if let experience { timerViewModel.numberOfIntervals = experience.intervals }
                    flow.next()
                }
                .buttonStyle(OnboardingPrimaryButtonStyle())
                .disabled(experience == nil)
                Button("Skip") { flow.next() }
                    .buttonStyle(OnboardingSecondaryButtonStyle())
            }
            .padding(.top, 4)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.58), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var ageCard: some View {
        VStack(spacing: 18) {
            Image(systemName: "heart.text.square.fill")
                .font(.system(size: 38, weight: .bold))
                .foregroundStyle(.white)
                .padding(16)
                .background(Circle().fill(Color.white.opacity(0.16)))

            Text("Let's personalize your training")
                .font(.system(.title, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            Text("We use your age to calculate your target heart rate zones. This helps you train at the right intensity for maximum VO₂ max improvement.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 8)

            Picker("Max HR method", selection: $timerViewModel.useCustomMaxHR) {
                Text("Based on age").tag(false)
                Text("Custom Heart Rate").tag(true)
            }
            .pickerStyle(.segmented)
            .colorMultiply(.white)
            .onChange(of: timerViewModel.useCustomMaxHR) { _, isCustom in
                if isCustom && timerViewModel.customMaxHR == 0 {
                    timerViewModel.customMaxHR = timerViewModel.maximumHeartRate
                }
            }

            VStack(spacing: 12) {
                if timerViewModel.useCustomMaxHR {
                    Picker("Max HR", selection: $timerViewModel.customMaxHR) {
                        ForEach(100...220, id: \.self) { bpm in
                            Text("\(bpm)").tag(bpm)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 120)
                    .clipped()
                    .colorScheme(.dark)
                } else {
                    Picker("Age", selection: $timerViewModel.userAge) {
                        ForEach(TimerViewModel.minimumSupportedAge...TimerViewModel.maximumSupportedAge, id: \.self) { age in
                            Text("\(age)").tag(age)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 120)
                    .clipped()
                    .colorScheme(.dark)
                    Text(timerViewModel.userAge >= 40
                         ? "Using Tanaka formula (208 − 0.7 × age)"
                         : "Using 220 − age")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                }

                Text("Your max heart rate: \(timerViewModel.maximumHeartRate) BPM")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.8))
            }
            .padding(.top, 8)
            .onAppear {
                if timerViewModel.useCustomMaxHR && timerViewModel.customMaxHR == 0 {
                    timerViewModel.customMaxHR = timerViewModel.maximumHeartRate
                }
            }

            VStack(spacing: 12) {
                Button("Continue") {
                    flow.next()
                }
                    .buttonStyle(OnboardingPrimaryButtonStyle())
            }
            .padding(.top, 8)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.58), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    /// Heart-rate source step: N4x4's zone coaching needs a live heart rate.
    /// Apple Watch needs no setup; a Bluetooth monitor can be paired inline.
    /// Fully skippable, and the Bluetooth permission prompt only ever fires on
    /// an explicit Connect tap inside MonitorPairingCompact.
    private var heartRateSourceCard: some View {
        VStack(spacing: 18) {
            Image(systemName: "bolt.heart.fill")
                .font(.system(size: 38, weight: .bold))
                .foregroundStyle(.white)
                .padding(16)
                .background(Circle().fill(Color.white.opacity(0.16)))

            Text("See your heart rate live")
                .font(.system(.title, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            Text("N4x4 coaches you into the right zone every interval — it needs a live heart rate to do that.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 8)

            VStack(spacing: 10) {
                HStack(spacing: 14) {
                    Image(systemName: "applewatch")
                        .font(.title3)
                        .frame(width: 28)
                        .foregroundStyle(.white)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Apple Watch")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text(timerViewModel.watchPaired
                             ? "Detected — just wear it. Nothing to set up."
                             : "Just wear it. Nothing to set up.")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.75))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    if timerViewModel.watchPaired {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(timerViewModel.watchPaired
                              ? Color.white.opacity(0.22) : Color.white.opacity(0.08))
                )

                // AirPods Pro 3 stream heart rate through an iOS 26 workout
                // session — a one-tap opt-in here (triggers the Health prompt).
                if #available(iOS 26.0, *) {
                    Button {
                        timerViewModel.appleSensorHREnabled.toggle()
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "airpods")
                                .font(.title3)
                                .frame(width: 28)
                                .foregroundStyle(.white)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("AirPods Pro 3")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Text(timerViewModel.appleSensorHREnabled
                                     ? "Heart rate enabled — wear them during workouts."
                                     : "Stream heart rate from your AirPods.")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.75))
                            }
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                            Image(systemName: timerViewModel.appleSensorHREnabled
                                  ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(timerViewModel.appleSensorHREnabled ? .green : .white)
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(timerViewModel.appleSensorHREnabled
                                      ? Color.white.opacity(0.22) : Color.white.opacity(0.08))
                        )
                    }
                }

                MonitorPairingCompact(manager: timerViewModel.bleHeartRateManager)
            }

            HeartRateStepFooter(
                manager: timerViewModel.bleHeartRateManager,
                watchPaired: timerViewModel.watchPaired,
                advance: flow.next
            )
            .padding(.top, 8)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.58), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var audioModeCard: some View {
        VStack(spacing: 18) {
            Image(systemName: "speaker.wave.2.fill")
                .font(.system(size: 38, weight: .bold))
                .foregroundStyle(.white)
                .padding(16)
                .background(Circle().fill(Color.white.opacity(0.16)))

            Text("How should we guide you?")
                .font(.system(.title, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)

            Text("You can change this any time in Settings.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.85))

            VStack(spacing: 10) {
                audioModeRow(
                    mode: .voice,
                    icon: "waveform",
                    description: "Hear what's coming and get hyped up. Music softens while we speak."
                )
                audioModeRow(
                    mode: .alarm,
                    icon: "bell.fill",
                    description: "A sharp beep at every interval change."
                )
                audioModeRow(
                    mode: .silent,
                    icon: "speaker.slash.fill",
                    description: "No audio alerts — keep an eye on the screen."
                )
            }

            Button("Continue") {
                flow.next()
            }
            .buttonStyle(OnboardingPrimaryButtonStyle())
            .padding(.top, 8)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.58), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func audioModeRow(mode: AudioMode, icon: String, description: String) -> some View {
        Button {
            timerViewModel.audioMode = mode
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title3)
                    .frame(width: 28)
                    .foregroundStyle(.white)
                VStack(alignment: .leading, spacing: 2) {
                    Text(mode.rawValue)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.75))
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Image(systemName: timerViewModel.audioMode == mode
                      ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(.white)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(timerViewModel.audioMode == mode
                          ? Color.white.opacity(0.22) : Color.white.opacity(0.08))
            )
        }
    }

    private var reminderDayCard: some View {
        let selectedCount = timerViewModel.selectedWeekdays.count
        let hasConsecutive = hasConsecutiveDays(timerViewModel.selectedWeekdays)

        return VStack(spacing: 18) {
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 38, weight: .bold))
                .foregroundStyle(.white)
                .padding(16)
                .background(Circle().fill(Color.white.opacity(0.16)))

            Text("Pick your training days")
                .font(.system(.title, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            // Recommendation based on goal tier
            Group {
                switch timerViewModel.vo2TargetTier {
                case .good:
                    Text("For your Good goal, 1 session per week is ideal. Consistency matters more than frequency.")
                case .amazing:
                    Text("For your Amazing goal, aim for 2 sessions per week to keep the adaptations coming.")
                case .elite:
                    Text("For your Elite goal, 3 sessions per week will drive serious VO₂ max gains.")
                case nil:
                    Text("One session a week is a solid start. Add a second when you're ready.")
                }
            }
            .font(.body)
            .multilineTextAlignment(.center)
            .foregroundStyle(.white.opacity(0.9))
            .padding(.horizontal, 8)

            // Day grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(TimerViewModel.reminderWeekdayOptions, id: \.value) { option in
                    Button(action: {
                        timerViewModel.toggleWeekday(option.value)
                    }) {
                        Text(String(option.title.prefix(3)))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(timerViewModel.isWeekdaySelected(option.value) ? .black : .white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(timerViewModel.isWeekdaySelected(option.value) ? Color.white : Color.white.opacity(0.2))
                            )
                    }
                }
            }
            .padding(.horizontal, 8)

            if selectedCount > 0 {
                Text("\(selectedCount) day\(selectedCount == 1 ? "" : "s") selected per week")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.8))
            }

            // Consecutive day warning
            if hasConsecutive {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.yellow)
                        .font(.footnote)
                    Text("Consecutive days aren't recommended — your muscles need 48–72 hours to recover and adapt between sessions.")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.9))
                }
                .padding(12)
                .background(Color.yellow.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
                .padding(.horizontal, 4)
            }

            VStack(spacing: 12) {
                Button("Save Training Days") {
                    saveReminderWeekdayAndContinue()
                }
                .buttonStyle(OnboardingPrimaryButtonStyle())
                .disabled(selectedCount == 0)
                Button("Skip") { skipReminderWeekdayAndContinue() }
                    .buttonStyle(OnboardingSecondaryButtonStyle())
            }
            .padding(.top, 4)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.58), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    /// Returns true if any two selected weekdays are adjacent in the calendar week.
    private func hasConsecutiveDays(_ days: [Int]) -> Bool {
        guard days.count >= 2 else { return false }
        let sorted = days.sorted()
        for i in 0..<(sorted.count - 1) {
            if sorted[i + 1] - sorted[i] == 1 { return true }
        }
        // Wrap-around: Saturday (7) and Sunday (1)
        return sorted.contains(7) && sorted.contains(1)
    }

    // MARK: - Welcome card

    private var welcomeCard: some View {
        VStack(spacing: 20) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 42, weight: .bold))
                .foregroundStyle(.white)
                .padding(18)
                .background(Circle().fill(Color.white.opacity(0.16)))

            Text("N4x4 — the ultimate way to improve your VO₂ max")
                .font(.system(.title, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            Text("N4x4 helps you train consistently to reach your VO₂ max goals through High Intensity Interval Training.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.88))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)

            VStack(spacing: 12) {
                Button(action: { flow.next() }) {
                    HStack(spacing: 8) {
                        Image(systemName: "doc.text.magnifyingglass")
                        Text("Show me how it works")
                    }
                }
                .buttonStyle(OnboardingPrimaryButtonStyle())

                // Skips only the educational cards — the modality question must
                // always be asked (it sets the user's default workout type).
                Button(action: { flow.go(to: .modality) }) {
                    Text("Skip intro, get started →")
                }
                .buttonStyle(OnboardingSecondaryButtonStyle())
            }
            .padding(.top, 4)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.58), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    // MARK: - Protocol basics card

    private var basicsCard: some View {
        VStack(spacing: 18) {
            Image(systemName: "doc.text.fill")
                .font(.system(size: 38, weight: .bold))
                .foregroundStyle(.white)
                .padding(16)
                .background(Circle().fill(Color.white.opacity(0.16)))

            Text("How N4x4 Works")
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(.white)

            // Protocol steps
            VStack(spacing: 10) {
                basicsStep(icon: "figure.walk",        color: Color(red: 0.35, green: 0.60, blue: 1.0),
                           label: "Warm-up",    detail: "5 minutes at an easy, increasing pace")
                basicsStep(icon: "bolt.fill",           color: .orange,
                           label: "Work Hard",  detail: "4 minutes · 85–95% max heart rate")
                basicsStep(icon: "heart.fill",          color: Color(red: 0.15, green: 0.80, blue: 0.50),
                           label: "Active Rest", detail: "3 minutes · 60–70% max heart rate")
                HStack(spacing: 8) {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.75))
                    Text("Repeat Work + Rest × 4 times")
                        .font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.9))
                }
                basicsStep(icon: "figure.walk.motion", color: .cyan,
                           label: "Cool-down",  detail: "3 minutes of light movement")
            }
            .padding(14)
            .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 14))

            // Key notes
            VStack(alignment: .leading, spacing: 6) {
                basicsNote("Can't speak in full sentences? You're at the right intensity.")
                basicsNote("Start with 2 intervals and build up to 4 over several weeks.")
                basicsNote("Allow 48–72 hours of recovery between sessions.")
                basicsNote("⚠️ Consult a healthcare professional if you have any health conditions.",
                           muted: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 12))

            VStack(spacing: 12) {
                Button("Choose Your Exercise →") { flow.next() }
                    .buttonStyle(OnboardingPrimaryButtonStyle())
            }
            .padding(.top, 4)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.58), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func basicsStep(icon: String, color: Color, label: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle().fill(color.opacity(0.22)).frame(width: 36, height: 36)
                Image(systemName: icon).font(.system(size: 14, weight: .semibold)).foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(label).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.9))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }
    }

    private func basicsNote(_ text: String, muted: Bool = false) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle().fill(Color.white.opacity(muted ? 0.2 : 0.4)).frame(width: 4, height: 4).padding(.top, 6)
            Text(text)
                .font(.caption)
                .foregroundStyle(.white.opacity(muted ? 0.75 : 0.95))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Modality card

    private var modalityCard: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 18) {
                Image(systemName: "figure.run.circle.fill")
                    .font(.system(size: 38, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(16)
                    .background(Circle().fill(Color.white.opacity(0.16)))

                Text("How will you train?")
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .foregroundStyle(.white)

                Text("Pick your exercise and we'll show you how to set it up for the best results.")
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.9))
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: 8) {
                    ForEach(TrainingModality.allCases, id: \.rawValue) { modality in
                        let isSelected = timerViewModel.preferredModality == modality
                        Button { timerViewModel.setPreferredModality(isSelected ? nil : modality) } label: {
                            HStack(spacing: 12) {
                                Image(systemName: modality.icon)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.white.opacity(isSelected ? 0.25 : 0.12), in: Circle())
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(modality.rawValue).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                                    Text(modality.tagline).font(.caption).foregroundStyle(.white.opacity(0.85))
                                }
                                .multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(.white)
                            }
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(isSelected ? Color.white.opacity(0.22) : Color.white.opacity(0.10))
                            )
                        }

                        if isSelected {
                            VStack(alignment: .leading, spacing: 10) {
                                modalityDetailRow(icon: "gearshape.fill", color: .white.opacity(0.8),
                                                  label: "Setup", text: modality.setup)
                                Divider().background(Color.white.opacity(0.15))
                                modalityDetailRow(icon: "bolt.fill", color: .orange,
                                                  label: "Work (4 min)", text: modality.workPhase)
                                Divider().background(Color.white.opacity(0.15))
                                modalityDetailRow(icon: "heart.fill", color: Color(red: 0.15, green: 0.80, blue: 0.50),
                                                  label: "Rest (3 min)", text: modality.restPhase)
                            }
                            .padding(14)
                            .background(Color.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 12))
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                }

                Button(timerViewModel.preferredModality != nil ? "Continue" : "Skip") { flow.next() }
                    .buttonStyle(OnboardingPrimaryButtonStyle())
                    .padding(.top, 4)
            }
            .padding(28)
            .frame(maxWidth: .infinity)
        }
        .background(Color.black.opacity(0.58), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func modalityDetailRow(icon: String, color: Color, label: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(label, systemImage: icon)
                .font(.caption.weight(.bold))
                .foregroundStyle(color)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.95))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var vo2GoalCard: some View {
        VStack(spacing: 18) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 38, weight: .bold))
                .foregroundStyle(.white)
                .padding(16)
                .background(Circle().fill(Color.white.opacity(0.16)))

            Text("Set a VO₂ max goal")
                .font(.system(.title, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)

            Text("We'll draw a target line on your progress chart. Adjust your sex below so the values match your physiology.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)

            Picker("Biological Sex", selection: $timerViewModel.userBiologicalSexRaw) {
                ForEach(BiologicalSex.allCases, id: \.rawValue) { sex in
                    Text(sex.rawValue).tag(sex.rawValue)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 8)

            VStack(spacing: 10) {
                ForEach(VO2TargetTier.allCases, id: \.rawValue) { tier in
                    let targetValue = TimerViewModel.vo2TargetValue(
                        age: timerViewModel.userAge,
                        sex: timerViewModel.userBiologicalSex,
                        tier: tier
                    )
                    let isSelected = timerViewModel.vo2TargetTier == tier
                    Button {
                        timerViewModel.vo2TargetTier = tier
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: tier.symbolName)
                                .font(.title3)
                                .frame(width: 28)
                                .foregroundStyle(.white)
                            VStack(alignment: .leading, spacing: 2) {
                                ViewThatFits(in: .horizontal) {
                                    HStack {
                                        Text(tier.rawValue).font(.headline)
                                        Spacer()
                                        Text("\(Int(targetValue)) mL/kg/min").font(.subheadline.monospacedDigit())
                                    }
                                    .fixedSize(horizontal: false, vertical: true)
                                    .lineLimit(1)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(tier.rawValue).font(.headline)
                                        Text("\(Int(targetValue)) mL/kg/min").font(.subheadline.monospacedDigit())
                                    }
                                }
                                .foregroundStyle(.white)
                                Text(tier.description)
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.75))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(.white)
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(isSelected ? Color.white.opacity(0.22) : Color.white.opacity(0.08))
                        )
                    }
                }
            }

            VStack(spacing: 12) {
                Button(timerViewModel.vo2TargetTier != nil ? "Continue" : "Skip") {
                    flow.next()
                }
                .buttonStyle(OnboardingPrimaryButtonStyle())

                if timerViewModel.vo2TargetTier != nil {
                    Button("Skip") {
                        timerViewModel.vo2TargetTier = nil
                        flow.next()
                    }
                    .buttonStyle(OnboardingSecondaryButtonStyle())
                }
            }
            .padding(.top, 8)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.58), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func permissionCard(
        icon: String,
        title: String,
        body: String,
        primaryTitle: String,
        secondaryTitle: String,
        primaryAction: @escaping () -> Void,
        secondaryAction: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 18) {
            Image(systemName: icon)
                .font(.system(size: 38, weight: .bold))
                .foregroundStyle(.white)
                .padding(16)
                .background(Circle().fill(Color.white.opacity(0.16)))

            Text(title)
                .font(.system(.title, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)

            Text(body)
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.9))

            VStack(spacing: 12) {
                Button(primaryTitle, action: primaryAction)
                    .buttonStyle(OnboardingPrimaryButtonStyle())
                Button(secondaryTitle, action: secondaryAction)
                    .buttonStyle(OnboardingSecondaryButtonStyle())
            }
            .padding(.top, 8)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.58), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func requestNotifications() {
        guard !isRequestingNotificationPermission else { return }
        isRequestingNotificationPermission = true

        timerViewModel.refreshNotificationPermissionState {
            defer { isRequestingNotificationPermission = false }

            switch timerViewModel.notificationPermissionState {
            case .granted:
                timerViewModel.notificationsEnabled = true
                flow.next()
            case .notDetermined, .unknown:
                timerViewModel.notificationsEnabled = true
                timerViewModel.requestNotificationPermission()
                flow.next()
            case .denied, .unavailable:
                flow.next()
            }
        }
    }

    private func saveReminderWeekdayAndContinue() {
        guard !isRequestingNotificationPermission else { return }
        isRequestingNotificationPermission = true

        timerViewModel.refreshNotificationPermissionState {
            defer { isRequestingNotificationPermission = false }
            let hasSelection = !timerViewModel.selectedWeekdaysList.isEmpty
            // This step just resolved permission; don't ask again two steps on.
            flow.notificationsHandled = true

            switch timerViewModel.notificationPermissionState {
            case .granted:
                timerViewModel.notificationsEnabled = true
                if hasSelection {
                    timerViewModel.enableRemindersWithSelectedDays()
                } else {
                    timerViewModel.workoutRemindersEnabled = false
                }
                flow.next()
            case .notDetermined, .unknown:
                timerViewModel.notificationsEnabled = true
                if hasSelection {
                    timerViewModel.enableRemindersWithSelectedDays()
                } else {
                    timerViewModel.workoutRemindersEnabled = false
                }
                timerViewModel.requestNotificationPermission()
                flow.next()
            case .denied, .unavailable:
                timerViewModel.workoutRemindersEnabled = false
                flow.next()
            }
        }
    }

    private func skipReminderWeekdayAndContinue() {
        flow.next()
    }

    private func requestHealth() {
        if timerViewModel.healthKitPermissionState == .granted,
           timerViewModel.heartRateWritePermissionState != .notDetermined,
           timerViewModel.heartRateWritePermissionState != .unknown {
            timerViewModel.healthKitEnabled = true
            timerViewModel.healthKitUserOptedOut = false
            timerViewModel.fetchVO2MaxSamples()
            flow.healthConnected = true
            flow.next()
            return
        }

        // Advance only after the system dialog has been shown and answered,
        // so fetchVO2MaxSamples() has valid auth before it runs.
        timerViewModel.requestHealthKitAuthorizationIfNeeded {
            flow.healthConnected = timerViewModel.healthKitEnabled
            flow.next()
        }
    }
}

/// Footer for the heart-rate onboarding step. Observes the Bluetooth manager
/// directly so the button label flips to "Continue" the moment a monitor
/// connects (the parent card doesn't observe the manager).
private struct HeartRateStepFooter: View {
    @ObservedObject var manager: BluetoothHeartRateManager
    let watchPaired: Bool
    let advance: () -> Void

    private var primaryTitle: String {
        if case .connected = manager.state { return "Continue" }
        return watchPaired ? "Continue" : "Skip"
    }

    var body: some View {
        VStack(spacing: 12) {
            Button(primaryTitle) { advance() }
                .buttonStyle(OnboardingPrimaryButtonStyle())

            Text("You can connect a monitor anytime in Settings.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
        }
    }
}

private struct OnboardingPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.white.opacity(configuration.isPressed ? 0.86 : 1.0), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.99 : 1)
            .opacity(isEnabled ? 1 : 0.4)
    }
}

private struct OnboardingSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.white.opacity(configuration.isPressed ? 0.12 : 0.16), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(0.25), lineWidth: 1)
            }
    }
}
