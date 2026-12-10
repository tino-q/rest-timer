import ActivityKit
import AlarmKit
import AppIntents
import Foundation
import SwiftUI
import UserNotifications

public struct RestAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        /// nil = session open, no timer running.
        public var start: Date?
        public var end: Date?
        /// The Live Activity's buttons. Carried in the state so the extension needs no shared storage.
        public var presets: [Int]

        public init(start: Date? = nil, end: Date? = nil, presets: [Int] = RestSession.presets) {
            self.start = start
            self.end = end
            self.presets = presets
        }

        // A Live Activity started by a version without presets still decodes.
        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            start = try c.decodeIfPresent(Date.self, forKey: .start)
            end = try c.decodeIfPresent(Date.self, forKey: .end)
            presets = try c.decodeIfPresent([Int].self, forKey: .presets) ?? RestSession.defaultPresets
        }
    }

    public init() {}
}

/// The one Live Activity of a workout. Timers update it; they never create a second one.
public enum RestSession {
    public static let defaultPresets = [60, 90, 120]
    static let presetsKey = "presets"
    static let alertID = "rest-end"

    public static var presets: [Int] {
        UserDefaults.standard.array(forKey: presetsKey) as? [Int] ?? defaultPresets
    }

    public static func setPresets(_ presets: [Int]) async {
        UserDefaults.standard.set(presets, forKey: presetsKey)
        guard let activity = Activity<RestAttributes>.activities.first else { return }
        var state = activity.content.state
        state.presets = presets
        await activity.update(ActivityContent(state: state, staleDate: activity.content.staleDate))
    }

    public static func label(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    public static var isOpen: Bool { !Activity<RestAttributes>.activities.isEmpty }

    public static var current: RestAttributes.ContentState {
        Activity<RestAttributes>.activities.first?.content.state ?? RestAttributes.ContentState()
    }

    public static func start(seconds: Int) async {
        let now = Date()
        let end = now.addingTimeInterval(TimeInterval(seconds))
        await show(RestAttributes.ContentState(start: now, end: end), staleDate: end)
        await scheduleEndAlert(after: seconds)
    }

    public static func cancel() async {
        await show(RestAttributes.ContentState(), staleDate: nil)
        cancelEndAlert()
    }

    public static func open() async {
        guard !isOpen else { return }
        await show(RestAttributes.ContentState(), staleDate: nil)
    }

    public static func close() async {
        for activity in Activity<RestAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        cancelEndAlert()
    }

    static func show(_ state: RestAttributes.ContentState, staleDate: Date?) async {
        let content = ActivityContent(state: state, staleDate: staleDate)
        if let activity = Activity<RestAttributes>.activities.first {
            await activity.update(content)
        } else {
            _ = try? Activity.request(attributes: RestAttributes(), content: content, pushType: nil)
        }
    }

    /// AlarmKit rings through silent mode and Focus; a notification is the fallback without its permission.
    static func scheduleEndAlert(after seconds: Int) async {
        cancelEndAlert()
        if #available(iOS 26.0, *), RestAlarm.isAuthorized {
            await RestAlarm.schedule(at: Date().addingTimeInterval(TimeInterval(seconds)))
            return
        }
        let content = UNMutableNotificationContent()
        content.title = "Rest's over"
        content.body = "On to the next set!"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false)
        try? await UNUserNotificationCenter.current()
            .add(UNNotificationRequest(identifier: alertID, content: content, trigger: trigger))
    }

    static func cancelEndAlert() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [alertID])
        if #available(iOS 26.0, *) {
            RestAlarm.cancel()
        }
    }
}

public struct RestAlarmMetadata: AlarmMetadata {
    /// The buttons shown on the Live Activity AlarmKit displays while ringing.
    public var presets: [Int]

    public init(presets: [Int]) {
        self.presets = presets
    }
}

/// A fixed-date alarm with only an alert: our own Live Activity already shows the countdown,
/// so AlarmKit only contributes the ring at the end.
@available(iOS 26.0, *)
public enum RestAlarm {
    /// One alarm at a time: rescheduling replaces it.
    static let id = UUID(uuidString: "6F1C2B3A-0D4E-4F5A-9B8C-7D6E5F4A3B2C")!

    public static var isAuthorized: Bool {
        AlarmManager.shared.authorizationState == .authorized
    }

    public static func requestAuthorization() async -> Bool {
        (try? await AlarmManager.shared.requestAuthorization()) == .authorized
    }

    static func schedule(at date: Date) async {
        let alert = AlarmPresentation.Alert(
            title: "Rest's over",
            stopButton: AlarmButton(text: "Listo", textColor: .white, systemImageName: "checkmark")
        )
        let attributes = AlarmAttributes(
            presentation: AlarmPresentation(alert: alert),
            metadata: RestAlarmMetadata(presets: RestSession.presets),
            tintColor: .orange
        )
        _ = try? await AlarmManager.shared.schedule(
            id: id,
            // «Listo» also resets the Live Activity: the system doesn't redraw it right at the end,
            // so it would sit on 0:00 until the next update.
            configuration: .alarm(schedule: .fixed(date), attributes: attributes, stopIntent: CancelRestIntent())
        )
    }

    static func cancel() {
        try? AlarmManager.shared.cancel(id: id)
    }
}

public struct StartRestIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "Start rest"

    @Parameter(title: "Seconds")
    public var seconds: Int

    public init() {}

    public init(seconds: Int) {
        self.seconds = seconds
    }

    public func perform() async throws -> some IntentResult {
        await RestSession.start(seconds: seconds)
        return .result()
    }
}

public struct CancelRestIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "Cancel rest"

    public init() {}

    public func perform() async throws -> some IntentResult {
        await RestSession.cancel()
        return .result()
    }
}
