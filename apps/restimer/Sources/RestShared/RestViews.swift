import SwiftUI

// Shared by the app screen and the Live Activity.
/// Text(timerInterval:) and ProgressView(timerInterval:) are redrawn by the system every second;
/// isStale flips at the staleDate, which RestSession sets to the end of the timer.
public struct Countdown: View {
    let state: RestAttributes.ContentState
    let isStale: Bool

    public init(state: RestAttributes.ContentState, isStale: Bool) {
        self.state = state
        self.isStale = isStale
    }

    public var body: some View {
        if let start = state.start, let end = state.end, !isStale, end > .now {
            Text(timerInterval: start...end, countsDown: true)
        } else if state.end != nil {
            Text("Go!")
        } else {
            Text("—")
        }
    }
}

public struct Ring: View {
    let state: RestAttributes.ContentState
    let isStale: Bool

    public init(state: RestAttributes.ContentState, isStale: Bool) {
        self.state = state
        self.isStale = isStale
    }

    public var body: some View {
        if let start = state.start, let end = state.end, !isStale, end > .now {
            ProgressView(timerInterval: start...end, countsDown: true) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .progressViewStyle(.circular)
            .tint(.orange)
        } else {
            Image(systemName: state.end == nil ? "timer" : "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(.orange)
        }
    }
}
