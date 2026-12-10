import ActivityKit
import RestShared
import SwiftUI
import UserNotifications

@main
struct RestTimerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var sessionOpen = RestSession.isOpen
    @State private var rest = RestSession.current
    @State private var presets = RestSession.presets
    @State private var notificationsAllowed = false
    @State private var alarmsAllowed = false

    var body: some View {
        VStack(spacing: 28) {
            Text("Rest Timer")
                .font(.largeTitle.bold())

            TimerDial(state: rest)
                .frame(width: 200, height: 200)

            HStack(spacing: 12) {
                ForEach(presets.indices, id: \.self) { i in
                    let seconds = presets[i]
                    Button(RestSession.label(seconds)) {
                        run { await RestSession.start(seconds: seconds) }
                    }
                    .font(.title2.monospacedDigit().bold())
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                }
            }

            Button("Cancel timer") { run { await RestSession.cancel() } }
                .buttonStyle(.bordered)

            VStack(spacing: 6) {
                Text("Rest times")
                    .font(.headline)
                ForEach(presets.indices, id: \.self) { i in
                    Stepper(value: $presets[i], in: 15...600, step: 15) {
                        Text(RestSession.label(presets[i]))
                            .font(.title3.monospacedDigit().bold())
                    }
                }
            }
            .frame(maxWidth: 220)
            .onChange(of: presets) { _, new in
                Task { await RestSession.setPresets(new) }
            }

            Divider()

            if sessionOpen {
                Button("End workout", role: .destructive) { run { await RestSession.close() } }
            } else {
                Button("Start workout") { run { await RestSession.open() } }
                    .buttonStyle(.borderedProminent)
            }

            VStack(spacing: 4) {
                Text("Live Activities: \(ActivityAuthorizationInfo().areActivitiesEnabled ? "on" : "OFF")")
                Text("Notifications: \(notificationsAllowed ? "allowed" : "not allowed")")
                Text("Alarm (rings on silent): \(alarmsAllowed ? "yes" : "no, using notifications")")
                Text(Bundle.main.bundleIdentifier ?? "-").monospaced()
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding()
        // The Live Activity buttons change the timer while the app is in the background.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refresh() }
        }
        .task {
            notificationsAllowed = (try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound])) ?? false
            if #available(iOS 26.0, *) {
                alarmsAllowed = await RestAlarm.requestAuthorization()
            }
        }
    }

    private func run(_ action: @escaping () async -> Void) {
        Task {
            await action()
            refresh()
        }
    }

    private func refresh() {
        sessionOpen = RestSession.isOpen
        rest = RestSession.current
    }
}

/// In the app the ring is drawn by hand: ProgressView(timerInterval:) only animates as a ring
/// inside a Live Activity, and here it renders as a spinner.
struct TimerDial: View {
    let state: RestAttributes.ContentState

    var body: some View {
        TimelineView(.animation) { context in
            let remaining = remainingFraction(at: context.date)
            ZStack {
                Circle()
                    .stroke(.orange.opacity(0.2), lineWidth: 16)
                Circle()
                    .trim(from: 0, to: remaining)
                    .stroke(.orange, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Countdown(state: state, isStale: remaining == 0)
                    .font(.system(size: 60, weight: .bold).monospacedDigit())
            }
        }
    }

    private func remainingFraction(at now: Date) -> Double {
        guard let start = state.start, let end = state.end, end > now else { return 0 }
        return end.timeIntervalSince(now) / end.timeIntervalSince(start)
    }
}
