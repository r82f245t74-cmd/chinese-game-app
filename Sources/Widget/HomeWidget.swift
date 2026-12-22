import SwiftUI
import WidgetKit

/// Home-screen widget. Fetches the same facts-only state.json as the
/// app (the widget does its own fetch — WidgetKit timelines are the one
/// place besides the app that touches the network, plan §5) and picks
/// the bundled face image via the shared decision logic.
struct HomeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "HomeWidget", provider: HomeProvider()) { entry in
            HomeWidgetView(entry: entry)
        }
        .configurationDisplayName("中国語ゲーム")
        .description("今日の進み具合と顔を表示します")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct HomeEntry: TimelineEntry {
    let date: Date
    /// nil when the fetch failed or returned a stale date — the view
    /// then shows placeholders instead of wrong numbers.
    let state: GameState?

    var face: FaceState {
        guard let state else { return .calm }
        return state.face(at: date)
    }
}

struct HomeProvider: TimelineProvider {
    func placeholder(in context: Context) -> HomeEntry {
        HomeEntry(date: Date(), state: nil)
    }

    func getSnapshot(in context: Context,
                     completion: @escaping (HomeEntry) -> Void) {
        Task {
            completion(HomeEntry(date: Date(),
                                 state: try? await GameStateFetcher.fetchValidated()))
        }
    }

    func getTimeline(in context: Context,
                     completion: @escaping (Timeline<HomeEntry>) -> Void) {
        Task {
            let now = Date()
            let entry = HomeEntry(date: now,
                                  state: try? await GameStateFetcher.fetchValidated(now: now))
            // Ask WidgetKit for another refresh in ~30 minutes. Actual
            // timing is up to iOS (plan §8, R4) — same behaviour class
            // as the current Scriptable widget.
            let next = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }
}

struct HomeWidgetView: View {
    let entry: HomeEntry

    var body: some View {
        HStack(spacing: 12) {
            Image(entry.face.assetName)
                .resizable()
                .scaledToFit()
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                if let state = entry.state {
                    Text("\(state.streakDays)日連続")
                        .font(.headline)
                    Text("今日 \(state.answeredToday)/\(state.target)問")
                        .font(.subheadline)
                    if state.answeredToday >= state.target {
                        Text("今日の分クリア！")
                            .font(.caption.bold())
                    }
                } else {
                    Text("中国語ゲーム")
                        .font(.headline)
                    Text("データ取得中…")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding()
    }
}
