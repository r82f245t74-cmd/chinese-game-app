import ActivityKit
import SwiftUI

/// Main screen: shows the current game state and is the ONLY place that
/// starts/updates the Live Activity (plan §5 — the Live Activity's views
/// never touch the network; the app fetches and pushes state into it).
struct ContentView: View {
    @State private var state: GameState?
    @State private var statusMessage: String = "まだ取得していません"
    @State private var isWorking = false

    var body: some View {
        VStack(spacing: 20) {
            Text("中国語ゲーム")
                .font(.largeTitle.bold())

            if let state {
                VStack(spacing: 8) {
                    Text("\(state.streakDays)日連続")
                        .font(.title2)
                    Text("今日 \(state.answeredToday)/\(state.target)問")
                        .font(.headline)
                    Text("顔：\(state.face().label)")
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("状態がありません")
                    .foregroundStyle(.secondary)
            }

            Button {
                Task { await refreshAndSync() }
            } label: {
                Text("状態を取得してライブアクティビティに反映")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(isWorking)

            Button(role: .destructive) {
                Task { await endAllActivities() }
            } label: {
                Text("ライブアクティビティを終了")
            }
            .disabled(isWorking)

            Text(statusMessage)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .task {
            // On launch: clean up yesterday's leftover activity (plan §6)
            // and refresh once so opening the app in the evening is all
            // it takes to start tonight's activity.
            await cleanUpStaleActivities()
            await refreshAndSync()
        }
    }

    // MARK: - Fetch + validate

    /// Fetches the state, validates its date, and syncs the Live
    /// Activity. On any failure the last good state is kept and the
    /// activity is left untouched (plan §5).
    private func refreshAndSync() async {
        isWorking = true
        defer { isWorking = false }
        do {
            let fetched = try await GameStateFetcher.fetchValidated()
            state = fetched
            await syncActivity(with: fetched)
            statusMessage = "更新しました（\(fetched.updatedAt)）"
        } catch GameStateFetcher.FetchError.staleDate(let found, _) {
            statusMessage = "サーバーのデータが今日のものではありません（\(found)）。前回の状態を維持しています"
        } catch {
            statusMessage = "取得に失敗しました。前回の状態を維持しています"
        }
    }

    // MARK: - Live Activity management

    /// Starts a new activity, or updates the existing one — never
    /// duplicates (plan §6: 既存のActivityがあれば更新）.
    private func syncActivity(with state: GameState) async {
        let content = ActivityContent(
            state: GameActivityAttributes.ContentState(
                face: state.face(),
                answeredToday: state.answeredToday,
                target: state.target,
                deadline: GameClock.tonightDeadline()
            ),
            staleDate: nil
        )

        if let existing = Activity<GameActivityAttributes>.activities.first(
            where: { $0.attributes.gameDate == state.date }
        ) {
            await existing.update(content)
        } else {
            // No activity for today yet. End anything left over from a
            // previous day first, then start fresh.
            await endAllActivities()
            do {
                _ = try Activity.request(
                    attributes: GameActivityAttributes(gameDate: state.date),
                    content: content,
                    pushType: nil // local updates only — no APNs (plan §3)
                )
            } catch {
                statusMessage = "ライブアクティビティを開始できませんでした: \(error.localizedDescription)"
            }
        }
    }

    /// Ends every running activity whose gameDate is not today.
    private func cleanUpStaleActivities() async {
        let today = GameClock.todayString()
        for activity in Activity<GameActivityAttributes>.activities
        where activity.attributes.gameDate != today {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    private func endAllActivities() async {
        for activity in Activity<GameActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}

#Preview {
    ContentView()
}
