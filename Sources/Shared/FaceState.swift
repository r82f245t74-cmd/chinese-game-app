import Foundation

/// The five faces the app can show. The raw value doubles as the asset
/// catalog image name suffix: the images live in the widget extension's
/// asset catalog as `face-calm`, `face-panic`, `face-sad`, `face-run`,
/// `face-happy`.
///
/// This file is compiled into BOTH the app target and the widget
/// extension target so the face decision exists in exactly one place
/// (plan §4: 顔の判定ロジックはアプリ側に一本化）.
enum FaceState: String, Codable, Hashable, Sendable {
    case calm
    case panic
    case sad
    case run
    case happy

    /// Asset catalog name of this face's image (in the extension target).
    var assetName: String { "face-\(rawValue)" }

    /// Short Japanese label used by the app UI.
    var label: String {
        switch self {
        case .calm:  return "通常"
        case .panic: return "焦り（21時〜）"
        case .sad:   return "悲しい（22時〜）"
        case .run:   return "走る（23時〜）"
        case .happy: return "クリア！"
        }
    }
}

/// Pure face decision, per plan §4/§6 rules:
/// - answered >= target          -> happy (cleared, regardless of hour)
/// - hour >= 23 (and not cleared) -> run
/// - hour >= 22                   -> sad
/// - hour >= 21                   -> panic
/// - otherwise                    -> calm
///
/// `hour` is the hour of day (0-23) in Asia/Tokyo.
func faceState(answeredToday: Int, target: Int, hour: Int) -> FaceState {
    if answeredToday >= target { return .happy }
    if hour >= 23 { return .run }
    if hour >= 22 { return .sad }
    if hour >= 21 { return .panic }
    return .calm
}

/// Convenience overload that extracts the Asia/Tokyo hour from a date.
func faceState(answeredToday: Int, target: Int, at date: Date) -> FaceState {
    faceState(answeredToday: answeredToday,
              target: target,
              hour: GameClock.hourInTokyo(at: date))
}

/// Shared Asia/Tokyo clock helpers. All "today" logic in the app and the
/// widget goes through here so the two targets can never disagree about
/// which day it is.
enum GameClock {
    static let timeZone = TimeZone(identifier: "Asia/Tokyo")!

    static var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        return cal
    }

    static func hourInTokyo(at date: Date) -> Int {
        calendar.component(.hour, from: date)
    }

    /// `yyyy-MM-dd` in Asia/Tokyo — the format used by state.json's `date`.
    static func todayString(at date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = timeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// 24:00 today in Asia/Tokyo (i.e. the start of tomorrow), used as the
    /// Live Activity countdown deadline. Per plan §6 this is a display
    /// target only; the activity itself is ended on the next app launch
    /// or by the system's 8-hour limit.
    static func tonightDeadline(from date: Date = Date()) -> Date {
        let startOfToday = calendar.startOfDay(for: date)
        // Force-unwrap is safe: adding one day to a valid start-of-day
        // always yields a date in the Gregorian calendar.
        return calendar.date(byAdding: .day, value: 1, to: startOfToday)!
    }
}
