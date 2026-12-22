import ActivityKit
import SwiftUI
import WidgetKit

/// Live Activity rendering (Lock Screen + Dynamic Island).
///
/// The views here are pure rendering: no network, no fetching (plan §5).
/// The face comes from the ContentState the app pushed; in v1 it stays
/// fixed until the app is opened again and pushes an update (plan §6).
/// Only the countdown advances on its own, via `Text(timerInterval:)`.
struct GameLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: GameActivityAttributes.self) { context in
            // Lock Screen / banner presentation
            LockScreenView(state: context.state)
                .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    FaceImage(face: context.state.face, size: 44)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    CountdownText(deadline: context.state.deadline)
                        .font(.title3.bold())
                        .monospacedDigit()
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text("今日 \(context.state.answeredToday)/\(context.state.target)問")
                        Spacer()
                        Text(context.state.face.label)
                            .foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                }
            } compactLeading: {
                FaceImage(face: context.state.face, size: 20)
            } compactTrailing: {
                CountdownText(deadline: context.state.deadline)
                    .monospacedDigit()
                    .frame(width: 52)
            } minimal: {
                FaceImage(face: context.state.face, size: 20)
            }
            .keylineTint(.orange)
        }
    }
}

private struct LockScreenView: View {
    let state: GameActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: 12) {
            FaceImage(face: state.face, size: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text("中国語ゲーム")
                    .font(.headline)
                Text("今日 \(state.answeredToday)/\(state.target)問")
                    .font(.subheadline)
                Text(state.face.label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack {
                Text("24時まで")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                CountdownText(deadline: state.deadline)
                    .font(.title3.bold())
                    .monospacedDigit()
            }
        }
    }
}

/// Bundled face image from THIS extension's asset catalog.
private struct FaceImage: View {
    let face: FaceState
    let size: CGFloat

    var body: some View {
        Image(face.assetName)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.2))
    }
}

/// Self-updating countdown text. The system re-renders this as time
/// passes; the app does not need to run (plan §4).
private struct CountdownText: View {
    let deadline: Date

    var body: some View {
        // timerInterval requires a range that starts at or before now
        // and ends after now; clamp defensively so a passed deadline
        // can never produce an invalid range.
        let now = Date()
        let end = max(deadline, now.addingTimeInterval(1))
        Text(timerInterval: now...end, countsDown: true)
    }
}
