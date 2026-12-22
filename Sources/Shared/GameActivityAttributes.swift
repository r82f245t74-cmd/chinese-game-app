import ActivityKit
import Foundation

/// Live Activity attributes for the evening pressure display.
///
/// Compiled into BOTH targets: the app requests/updates activities with
/// it, the widget extension renders them. The face PNGs themselves live
/// in the extension's asset catalog; the ContentState only carries the
/// `FaceState` raw value, so the whole state stays far below
/// ActivityKit's 4 KB limit (plan §4).
struct GameActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// Face fixed at start/update time (plan §6: the face does NOT
        /// switch by clock inside the activity in v1 — that is
        /// experiment E1. It changes when the app is opened and pushes
        /// an update.)
        var face: FaceState
        var answeredToday: Int
        var target: Int
        /// Countdown target: 24:00 today (Asia/Tokyo). The countdown
        /// itself is rendered with `Text(timerInterval:countsDown:)`,
        /// which the system advances without the app running.
        var deadline: Date
    }

    /// The `yyyy-MM-dd` (Asia/Tokyo) this activity belongs to. Used on
    /// launch to detect and clean up yesterday's leftover activity
    /// (plan §6).
    var gameDate: String
}
