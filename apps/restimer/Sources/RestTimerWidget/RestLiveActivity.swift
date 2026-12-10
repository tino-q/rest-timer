import ActivityKit
import AlarmKit
import AppIntents
import RestShared
import SwiftUI
import WidgetKit

@main
struct RestWidgetBundle: WidgetBundle {
    var body: some Widget {
        RestLiveActivity()
        if #available(iOS 26.0, *) {
            RestAlarmActivity()
        }
    }
}

/// AlarmKit shows its own Live Activity while the alarm rings; it needs a view from us.
@available(iOS 26.0, *)
struct RestAlarmActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AlarmAttributes<RestAlarmMetadata>.self) { context in
            VStack(spacing: 12) {
                Text("Go!")
                    .font(.system(size: 34, weight: .bold))
                PresetButtons(presets: context.attributes.metadata?.presets ?? RestSession.defaultPresets)
            }
            .foregroundStyle(.white)
            .padding(14)
            .activityBackgroundTint(.black.opacity(0.7))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    Text("Go!").font(.title.bold())
                }
                DynamicIslandExpandedRegion(.bottom) {
                    PresetButtons(presets: context.attributes.metadata?.presets ?? RestSession.defaultPresets)
                }
            } compactLeading: {
                Image(systemName: "alarm.fill").foregroundStyle(.orange)
            } compactTrailing: {
                Text("Go!")
            } minimal: {
                Image(systemName: "alarm.fill").foregroundStyle(.orange)
            }
        }
    }
}

struct RestLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestAttributes.self) { context in
            LockScreenView(state: context.state, isStale: context.isStale)
                .activityBackgroundTint(.black.opacity(0.7))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Countdown(state: context.state, isStale: context.isStale)
                        .font(.title.monospacedDigit().bold())
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Ring(state: context.state, isStale: context.isStale)
                        .frame(width: 44, height: 44)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    PresetButtons(presets: context.state.presets)
                }
            } compactLeading: {
                Countdown(state: context.state, isStale: context.isStale)
                    .monospacedDigit()
                    .foregroundStyle(.orange)
                    .frame(width: 44)
            } compactTrailing: {
                Ring(state: context.state, isStale: context.isStale)
            } minimal: {
                Ring(state: context.state, isStale: context.isStale)
            }
        }
    }
}

struct LockScreenView: View {
    let state: RestAttributes.ContentState
    let isStale: Bool

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                Ring(state: state, isStale: isStale)
                    .frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 0) {
                    Text("REST")
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                    Countdown(state: state, isStale: isStale)
                        .font(.system(size: 34, weight: .bold).monospacedDigit())
                }
                Spacer()
            }
            PresetButtons(presets: state.presets)
        }
        .foregroundStyle(.white)
        .padding(14)
    }
}

struct PresetButtons: View {
    let presets: [Int]

    var body: some View {
        HStack(spacing: 8) {
            ForEach(presets.indices, id: \.self) { i in
                let seconds = presets[i]
                Button(intent: StartRestIntent(seconds: seconds)) {
                    Text(RestSession.label(seconds))
                        .font(.headline.monospacedDigit())
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
            }
            Button(intent: CancelRestIntent()) {
                Image(systemName: "xmark")
                    .font(.headline)
            }
            .buttonStyle(.bordered)
            .tint(.gray)
        }
    }
}
