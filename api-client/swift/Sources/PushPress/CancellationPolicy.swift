import Foundation

/// Core calendar Z-suffixed values are gym wall times (see protocol/CANCELLATION.md).
/// Fail closed on unknown formats/timezones/offset conventions and ambiguous DST wall times.
enum CancellationPolicy {
    static func times(rawStart: String, timezone: String, offsetMinutes: Int) throws -> (start: Date, cutoff: Date) {
        guard TimeZone.knownTimeZoneIdentifiers.contains(timezone), let zone = TimeZone(identifier: timezone),
              (-10080...0).contains(offsetMinutes),
              rawStart.range(of: #"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.000Z$"#, options: .regularExpression) != nil else {
            throw PushPressError.invalidInput("Cancellation timezone, timestamp or late-cancel offset is unsupported. Nothing was cancelled.")
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = zone
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        formatter.isLenient = false
        guard let start = formatter.date(from: rawStart), formatter.string(from: start) == rawStart,
              ![-7200.0, -3600, -1800, 1800, 3600, 7200].contains(where: {
                  formatter.string(from: start.addingTimeInterval($0)) == rawStart
              }) else {
            throw PushPressError.invalidInput("The gym wall time is invalid or ambiguous. Nothing was cancelled.")
        }
        return (start, start.addingTimeInterval(Double(offsetMinutes) * 60))
    }

    static func requireEarly(cutoff: Date, now: Date) throws {
        // A small margin avoids sending at the boundary while the request is in transit.
        guard cutoff.timeIntervalSince(now) > 30 else {
            throw PushPressError.invalidInput("Cancellation is inside or within 30 seconds of the late-cancel window. Fees or lost credit may apply; this tool will not cancel.")
        }
    }
}
