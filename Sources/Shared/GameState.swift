import Foundation

/// The facts-only state published by the server-side cron to the PUBLIC
/// `chinese-game-state` repository (plan §5). It deliberately contains
/// no face and no notification text — the face is decided on-device by
/// the shared logic in FaceState.swift.
struct GameState: Codable, Equatable, Sendable {
    /// `yyyy-MM-dd` (Asia/Tokyo) this state belongs to.
    let date: String
    /// Questions answered today in the Chinese listening game.
    let answeredToday: Int
    /// Daily target (10).
    let target: Int
    /// Consecutive days the target was reached.
    let streakDays: Int
    /// ISO-8601 timestamp of the last server-side sync.
    let updatedAt: String

    /// Where the state is published. Public repo, facts only — no token
    /// is needed (or allowed, plan §11) to read it.
    static let remoteURL = URL(
        string: "https://raw.githubusercontent.com/r82f245t74-cmd/chinese-game-state/main/state.json"
    )!

    /// True when this state belongs to today (Asia/Tokyo). Stale states
    /// must never be presented as today's numbers (plan §5).
    func isForToday(now: Date = Date()) -> Bool {
        date == GameClock.todayString(at: now)
    }

    /// Face for this state at the given moment.
    func face(at date: Date = Date()) -> FaceState {
        faceState(answeredToday: answeredToday, target: target, at: date)
    }
}

/// Fetches and validates the remote state. Used by the app (to drive the
/// Live Activity) and by the home-screen widget's timeline provider.
enum GameStateFetcher {
    enum FetchError: Error {
        case badResponse
        case staleDate(found: String, expected: String)
    }

    /// Downloads state.json and validates that its `date` is today in
    /// Asia/Tokyo. Throws `FetchError.staleDate` for yesterday's (or any
    /// other day's) data so callers keep their last good state instead
    /// of showing wrong numbers.
    static func fetchValidated(now: Date = Date()) async throws -> GameState {
        let (data, response) = try await URLSession.shared.data(from: GameState.remoteURL)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw FetchError.badResponse
        }
        let state = try JSONDecoder().decode(GameState.self, from: data)
        guard state.isForToday(now: now) else {
            throw FetchError.staleDate(found: state.date,
                                       expected: GameClock.todayString(at: now))
        }
        return state
    }
}
