import Foundation

/// Maps times of one day to positions from 0 to 1 on the timeline bar.
/// Shows 8:00 to 23:00, and grows when a session lies outside those hours.
public struct TimelineScale: Equatable {
    public let startHour: Int
    public let endHour: Int
    private let day: DateInterval
    private let calendar: Calendar

    public init(slices: [DaySlice], day date: Date, calendar: Calendar = .autoupdatingCurrent) {
        self.calendar = calendar
        day = calendar.dateInterval(of: .day, for: date) ?? DateInterval(start: date, duration: 86_400)
        var first = 8.0
        var last = 23.0
        for slice in slices {
            first = min(first, Self.hour(of: slice.start, in: day, calendar: calendar))
            last = max(last, Self.hour(of: slice.end, in: day, calendar: calendar))
        }
        startHour = Int(first.rounded(.down))
        endHour = Int(last.rounded(.up))
    }

    /// Position on the bar, or a value outside 0...1 when the time is not covered.
    public func position(of date: Date) -> Double {
        position(ofHour: Self.hour(of: date, in: day, calendar: calendar))
    }

    public func position(ofHour hour: Double) -> Double {
        (hour - Double(startHour)) / Double(endHour - startHour)
    }

    private static func hour(of date: Date, in day: DateInterval, calendar: Calendar) -> Double {
        if date <= day.start { return 0 }
        if date >= day.end { return 24 }
        let parts = calendar.dateComponents([.hour, .minute, .second], from: date)
        return Double(parts.hour ?? 0) + Double(parts.minute ?? 0) / 60 + Double(parts.second ?? 0) / 3600
    }
}
