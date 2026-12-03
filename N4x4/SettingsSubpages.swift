// SettingsSubpages.swift
// Detail pages for the restructured Settings (v4.6): the top level in
// SettingsView.swift shows grouped rows with value previews; every page here
// is a plain Form pushed via NavigationLink. All bindings stay on
// TimerViewModel — this file moves UI, not logic.

import SwiftUI
import AVFoundation
import WatchConnectivity
import HealthKit
import UIKit

// MARK: - Shared row components

/// iOS Settings-style icon tile: white SF Symbol on a small colored
/// rounded square.
struct SettingsIconTile: View {
    let systemName: String
    let tint: Color

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 28, height: 28)
            .background(RoundedRectangle(cornerRadius: 6.5, style: .continuous).fill(tint))
    }
}

/// Top-level row: icon tile · title · current value · chevron (from the
/// NavigationLink). The value preview is what saves the tap.
struct SettingsRow<Destination: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let icon: String
    let tint: Color
    let title: String
    var value: String = ""
    @ViewBuilder let destination: () -> Destination

    var body: some View {
        NavigationLink {
            destination()
        } label: {
            HStack(alignment: dynamicTypeSize.isAccessibilitySize ? .top : .center, spacing: 12) {
                SettingsIconTile(systemName: icon, tint: tint)
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title).fixedSize(horizontal: false, vertical: true)
                        if !value.isEmpty {
                            Text(value).foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text(title)
                    Spacer()
                    if !value.isEmpty {
                        Text(value)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
        }
    }
}

/// Inline "permission denied" note with a jump to the system Settings app.
struct PermissionDeniedNote: View {
    let message: String
    @ObservedObject var viewModel: TimerViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(message)
                .font(.footnote)
                .foregroundColor(.secondary)
            Button("Open Settings") {
                viewModel.openAppSettings()
            }
            .font(.footnote)
        }
        .padding(.vertical, 4)
    }
}

/// Mon–Sun selection grid shared by the Training Days page (same look as the
/// one that lived in the flat Settings form).
struct WeekdaySelectionGrid: View {
    @ObservedObject var viewModel: TimerViewModel

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
            ForEach(TimerViewModel.reminderWeekdayOptions, id: \.value) { option in
                Button(action: {
                    viewModel.toggleWeekday(option.value)
                }) {
                    Text(String(option.title.prefix(3)))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(viewModel.isWeekdaySelected(option.value) ? .white : .primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(viewModel.isWeekdaySelected(option.value) ? Color.accentColor : Color.gray.opacity(0.2))
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

func settingsHasConsecutiveDays(_ days: [Int]) -> Bool {
    guard days.count >= 2 else { return false }
    let sorted = days.sorted()
    for i in 0..<(sorted.count - 1) {
        if sorted[i + 1] - sorted[i] == 1 { return true }
    }
    return sorted.contains(7) && sorted.contains(1)
}

// MARK: - Training Days & Reminders

struct TrainingDaysSettingsView: View {
    @ObservedObject var viewModel: TimerViewModel

    var body: some View {
        Form {
            Section(
                header: Text("Weekly Schedule"),
                footer: Text(scheduleFooter)
            ) {
                WeekdaySelectionGrid(viewModel: viewModel)
                if settingsHasConsecutiveDays(viewModel.selectedWeekdays) {
                    Label(
                        "Consecutive days aren't recommended — allow 48–72 hours of recovery between sessions.",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.footnote)
                    .foregroundColor(.orange)
                }
            }

            Section(
                header: Text("Reminders"),
                footer: Text("Night-before arrives at 8pm, morning-of at 8am. Comeback nudges follow up daily at 10am after a missed training day, until you train.")
            ) {
                Toggle("Night-Before Reminder", isOn: $viewModel.nightBeforeReminderEnabled)
                Toggle("Morning-Of Reminder", isOn: $viewModel.morningOfReminderEnabled)
                Toggle("Comeback Nudges", isOn: $viewModel.comebackNudgesEnabled)
            }

            Section(
                header: Text("During Workouts"),
                footer: Text("Notifies you at each interval change when the screen is locked.")
            ) {
                Toggle("Interval Change Notifications", isOn: $viewModel.notificationsEnabled)
                if viewModel.notificationPermissionState == .denied {
                    PermissionDeniedNote(
                        message: "Notifications are denied for N4x4. Enable them in Settings to receive interval and reminder alerts.",
                        viewModel: viewModel
                    )
                }
            }
        }
        .navigationTitle("Training Days")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { viewModel.refreshNotificationPermissionState() }
    }

    private var scheduleFooter: String {
        let count = viewModel.selectedWeekdays.count
        guard count > 0 else { return "Pick the days you plan to train." }
        return "\(count) day\(count == 1 ? "" : "s") per week. Leave 48–72 hours between sessions."
    }
}

// MARK: - Intervals & Durations

struct IntervalSettingsView: View {
    @ObservedObject var viewModel: TimerViewModel

    var body: some View {
        Form {
            if viewModel.workoutStartDate != nil {
                Section {
                    Text("Changes apply to your next workout. Your current session keeps its original plan.")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
            Section(
                header: Text("Structure"),
                footer: Text("The classic protocol is 4 × 4 minutes. Start with 2 and build up.")
            ) {
                Stepper(value: $viewModel.numberOfIntervals, in: 1...10) {
                    Text("Intervals: \(viewModel.numberOfIntervals)")
                }
            }

            Section(header: Text("Durations (Minutes)")) {
                Stepper(value: $viewModel.warmupDuration, in: 0...600, step: 60) {
                    Text("Warm-Up: \(Int(viewModel.warmupDuration / 60)) min")
                }
                Stepper(value: $viewModel.highIntensityDuration, in: 60...600, step: 60) {
                    Text("High Intensity: \(Int(viewModel.highIntensityDuration / 60)) min")
                }
                Stepper(value: $viewModel.restDuration, in: 60...600, step: 60) {
                    Text("Recovery: \(Int(viewModel.restDuration / 60)) min")
                }
                Toggle("Cool-Down", isOn: $viewModel.cooldownEnabled)
                if viewModel.cooldownEnabled {
                    Stepper(value: $viewModel.cooldownDuration, in: 60...600, step: 60) {
                        Text("Cool-Down: \(Int(viewModel.cooldownDuration / 60)) min")
                    }
                }
            }

            Section(
                header: Text("Skipping"),
                footer: Text("Ask before a tap on Skip ends an interval early.")
            ) {
                Toggle("Confirm Cool-Down Skip", isOn: $viewModel.confirmSkipCooldown)
                Toggle("Confirm Other Skips", isOn: $viewModel.confirmSkipOtherIntervals)
            }
            Section {
                Toggle("Show Bonus Round Button", isOn: $viewModel.bonusRoundEnabled)
                    .accessibilityIdentifier("bonus-round-setting")
            } header: { Text("Bonus Round") } footer: {
                Text("Show +1 Bonus Round during the final work interval on iPhone and Watch. Adds recovery and one more work interval before cooldown, for this workout only.")
            }
        }
        .navigationTitle("Intervals")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Audio

struct AudioSettingsView: View {
    @ObservedObject var viewModel: TimerViewModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Form {
            Section(footer: Text(modeDescription)) {
                Picker("Audio Cues", selection: $viewModel.audioMode) {
                    ForEach(AudioMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }

            if viewModel.audioMode == .voice {
                Section {
                    Picker("Voice", selection: $viewModel.speechVoiceIdentifier) {
                        Text("Default (current voice)").tag("")
                        if viewModel.selectedSpeechVoiceUnavailable {
                            Text("Unavailable voice (using default)").tag(viewModel.speechVoiceIdentifier)
                        }
                        ForEach(viewModel.speechVoiceOptions) { voice in
                            Text(voice.label).tag(voice.id)
                                .accessibilityIdentifier("speech-voice-option-\(voice.id)")
                        }
                    }
                    .pickerStyle(.navigationLink)
                    .accessibilityIdentifier("speech-voice-picker")
                    Button {
                        viewModel.previewSpeechVoice()
                    } label: {
                        Label("Preview Voice", systemImage: "play.circle")
                    }
                    .accessibilityIdentifier("speech-voice-preview")
                    .disabled(viewModel.workoutStartDate != nil || viewModel.isRunning)
                    if viewModel.selectedSpeechVoiceUnavailable {
                        Text("Your selected voice is no longer installed. The default voice is used until it becomes available again.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    if viewModel.workoutStartDate != nil {
                        Text("Preview is available between workouts. Voice changes apply to the next spoken cue.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                } header: { Text("Spoken Voice") } footer: {
                    Text(voiceHelp)
                }
                Section(header: Text("Voice Prompts")) {
                    Toggle("Halfway Prompts", isOn: $viewModel.halfwayVoicePromptsEnabled)
                    Toggle("10-Second Warnings", isOn: $viewModel.tenSecondVoicePromptsEnabled)
                }
            }
        }
        .navigationTitle("Audio")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { viewModel.refreshSpeechVoiceOptions() }
        .onReceive(NotificationCenter.default.publisher(for: AVSpeechSynthesizer.availableVoicesDidChangeNotification)
            .receive(on: DispatchQueue.main)) { _ in
            viewModel.refreshSpeechVoiceOptions()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { viewModel.refreshSpeechVoiceOptions() }
            else { viewModel.stopSpeechVoicePreview() }
        }
        .onChange(of: viewModel.audioMode) { _, _ in viewModel.stopSpeechVoicePreview() }
        .onDisappear { viewModel.stopSpeechVoicePreview() }
    }

    private var voiceHelp: String {
        let settings: String
        if #available(iOS 26.0, *) { settings = "Read & Speak" }
        else { settings = "Spoken Content" }
        return "The default voice stays unchanged. Choose an installed Apple voice for English cues. For more voices, open iPhone Settings → Accessibility → \(settings) → Voices → English and download an Enhanced or Premium voice, then return here."
    }

    private var modeDescription: String {
        switch viewModel.audioMode {
        case .alarm:
            return "A beep plays at each interval change (foreground only)."
        case .voice:
            return "Voice cues at start, halfway, and 10 seconds to go. Music softens while speaking."
        case .silent:
            return "No audio alerts. Watch the screen for interval changes."
        }
    }
}

// MARK: - Haptics

struct HapticsSettingsView: View {
    @ObservedObject var viewModel: TimerViewModel

    var body: some View {
        Form {
            Section(
                footer: Text("Vibrates on both iPhone and Apple Watch, regardless of the audio mode. Countdown into every interval change: two short taps at 3 and 2 seconds out, then one long buzz as the new interval starts. The end of the final interval gets just the two short taps.")
            ) {
                Toggle("Interval Haptics", isOn: $viewModel.hapticsEnabled)
            }
        }
        .navigationTitle("Haptics")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Heart-Rate Zones & Alerts

struct ZoneSettingsView: View {
    @ObservedObject var viewModel: TimerViewModel

    var body: some View {
        Form {
            Section(
                header: Text("Max Heart Rate"),
                footer: Text(viewModel.useCustomMaxHR
                             ? "Using your custom maximum."
                             : (viewModel.userAge >= 40
                                ? "Estimated with the Tanaka formula (208 − 0.7 × age)."
                                : "Estimated with 220 − age."))
            ) {
                Picker("Method", selection: $viewModel.useCustomMaxHR) {
                    Text("Based on Age").tag(false)
                    Text("Custom").tag(true)
                }
                .pickerStyle(.segmented)
                .onChange(of: viewModel.useCustomMaxHR) { _, isCustom in
                    if isCustom && viewModel.customMaxHR == 0 {
                        viewModel.customMaxHR = viewModel.maximumHeartRate
                    }
                }

                if viewModel.useCustomMaxHR {
                    Picker("Max Heart Rate", selection: $viewModel.customMaxHR) {
                        ForEach(100...220, id: \.self) { bpm in
                            Text("\(bpm) BPM").tag(bpm)
                        }
                    }
                } else {
                    Picker("Age", selection: $viewModel.userAge) {
                        ForEach(TimerViewModel.minimumSupportedAge...TimerViewModel.maximumSupportedAge, id: \.self) { age in
                            Text("\(age)").tag(age)
                        }
                    }
                }

                LabeledContent("Your Max Heart Rate") {
                    Text("\(viewModel.maximumHeartRate) BPM")
                }
            }

            Section(header: Text("Target Zones")) {
                HeartRateGuidanceCard(viewModel: viewModel, showInstructions: false)
                    .listRowInsets(EdgeInsets())
            }

            Section(
                header: Text("Zone Alerts"),
                footer: Text("When your heart rate drifts outside the target zone for the current interval, N4x4 nudges you back. Alerts wait for your heart rate to settle after each interval and never fire more than once a minute. Requires live heart rate from an Apple Watch or a Bluetooth monitor.")
            ) {
                Toggle("Haptic (Apple Watch)", isOn: $viewModel.zoneHapticAlertsEnabled)
                Toggle("Voice (iPhone)", isOn: $viewModel.zoneVoiceAlertsEnabled)
                Toggle("Visual (colour the heart rate)", isOn: $viewModel.zoneVisualAlertsEnabled)
            }
        }
        .navigationTitle("Heart-Rate Zones")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// Existing destinations route to the consolidated settings screen.
struct AppleWatchSettingsView: View {
    @ObservedObject var viewModel: TimerViewModel
    var body: some View { HealthDevicesView(viewModel: viewModel, initialSection: .devices) }
}
struct HeartRateMonitorSettingsView: View {
    @ObservedObject var viewModel: TimerViewModel
    var body: some View { HealthDevicesView(viewModel: viewModel, initialSection: .devices) }
}
struct HeartRateSourcesSettingsView: View {
    @ObservedObject var viewModel: TimerViewModel
    var body: some View { HealthDevicesView(viewModel: viewModel, initialSection: .sources) }
}
struct AppleHealthSettingsView: View {
    @ObservedObject var viewModel: TimerViewModel
    var body: some View { HealthDevicesView(viewModel: viewModel) }
}
struct AppleHealthTroubleshootView: View {
    @ObservedObject var viewModel: TimerViewModel
    var body: some View { HealthDevicesView(viewModel: viewModel, initialSection: .help) }
}

// MARK: - VO₂ Max Goal

struct VO2GoalSettingsView: View {
    @ObservedObject var viewModel: TimerViewModel

    var body: some View {
        Form {
            Section(
                footer: Text(footerText)
            ) {
                Picker("Biological Sex", selection: $viewModel.userBiologicalSexRaw) {
                    ForEach(BiologicalSex.allCases, id: \.rawValue) { sex in
                        Text(sex.rawValue).tag(sex.rawValue)
                    }
                }

                Picker("Goal", selection: $viewModel.vo2TargetTierRaw) {
                    Text("None").tag("")
                    ForEach(VO2TargetTier.allCases, id: \.rawValue) { tier in
                        let value = TimerViewModel.vo2TargetValue(
                            age: viewModel.userAge,
                            sex: viewModel.userBiologicalSex,
                            tier: tier
                        )
                        Text("\(tier.rawValue) — \(Int(value)) mL/kg/min").tag(tier.rawValue)
                    }
                }
            }
        }
        .navigationTitle("VO₂ Max Goal")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var footerText: String {
        if let target = viewModel.vo2MaxTarget, let tier = viewModel.vo2TargetTier {
            return "Target: \(Int(target)) mL/kg/min (\(tier.description)) — drawn as a line on your progress chart."
        }
        return "Sets a target line on your VO₂ max progress chart."
    }
}

// MARK: - Display

struct DisplaySettingsView: View {
    @ObservedObject var viewModel: TimerViewModel
    @AppStorage(AppAppearance.storageKey) private var appearanceRaw = AppAppearance.standard.rawValue

    // Native menu pickers flatten gradient symbol styles to their tint. A tiny
    // original-rendering bitmap preserves all three colors in the menu and row.
    private static let christmasSwatch: UIImage = {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 21, height: 21))
        return renderer.image { context in
            context.cgContext.addEllipse(in: CGRect(x: 0, y: 0, width: 21, height: 21))
            context.cgContext.clip()
            let theme = AppAppearance.christmas
            for (index, color) in [theme.workAccent, theme.recoveryAccent, theme.accent].enumerated() {
                context.cgContext.setFillColor(UIColor(color).cgColor)
                context.cgContext.fill(CGRect(x: index * 7, y: 0, width: 7, height: 21))
            }
        }.withRenderingMode(.alwaysOriginal)
    }()

    var body: some View {
        Form {
            Section {
                Picker("Appearance", selection: Binding(
                    get: { AppAppearance(storedValue: appearanceRaw) },
                    set: { viewModel.appearance = $0 }
                )) {
                    ForEach(AppAppearance.allCases) { appearance in
                        Label { Text(appearance.title) } icon: {
                            if appearance == .christmas {
                                Image(uiImage: Self.christmasSwatch).renderingMode(.original)
                            } else {
                                Image(systemName: "circle.lefthalf.filled")
                                    .foregroundStyle(appearance.workAccent, appearance.recoveryAccent)
                            }
                        }.tag(appearance)
                    }
                }
                .accessibilityIdentifier("Appearance")
                .accessibilityValue(AppAppearance(storedValue: appearanceRaw).title)
            } footer: {
                Text("Choose Default, warm Fall Colors or festive Christmas. Your choice stays on until you change it. Heart-rate zone colors stay the same. Christmas snow respects Reduce Motion.")
            }
            Section(
                footer: Text("Live Activity shows the interval countdown on the Lock Screen and Dynamic Island during a workout.")
            ) {
                Toggle("Keep Screen Awake During Workouts", isOn: $viewModel.preventSleep)
                Toggle("Live Activity / Dynamic Island", isOn: $viewModel.liveActivitiesEnabled)
            }
        }
        .navigationTitle("Display")
        .navigationBarTitleDisplayMode(.inline)
    }
}
