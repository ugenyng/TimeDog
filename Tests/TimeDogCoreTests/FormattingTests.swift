import Foundation
import Testing
@testable import TimeDogCore

@Suite struct FormattingTests {
    @Test func shortDurations() {
        #expect(DurationFormat.short(12) == "12s")
        #expect(DurationFormat.short(45 * 60 + 30) == "45m")
        #expect(DurationFormat.short(3600 + 5 * 60) == "1h 05m")
        #expect(DurationFormat.short(-5) == "0s")
        #expect(DurationFormat.short(3660, units: DurationUnits(hour: "ч", minute: "м", second: "с")) == "1ч 01м")
    }

    @Test func timerDigits() {
        #expect(DurationFormat.timer(5 * 60 + 9) == ("0:05", "09"))
        #expect(DurationFormat.timer(3600 + 20 * 60 + 23) == ("1:20", "23"))
        #expect(DurationFormat.menuBar(5 * 60 + 9) == "5:09")
        #expect(DurationFormat.menuBar(3600 + 5 * 60 + 9) == "1:05:09")
    }

    @Test func hexColors() throws {
        let color = try #require(HexColor.components("#FF0080"))
        #expect(color.red == 1 && color.green == 0 && abs(color.blue - 128.0 / 255) < 0.001)
        #expect(HexColor.components("") == nil)
        #expect(HexColor.components("#12345G") == nil)
    }
}

@Suite struct TimelineScaleTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func date(_ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 3, day: 10, hour: hour, minute: minute))!
    }

    private func slice(_ start: Date, _ end: Date) -> DaySlice {
        DaySlice(entryID: UUID(), task: "Task", projectID: nil, start: start, end: end)
    }

    @Test func showsTheWorkingDayByDefault() {
        let scale = TimelineScale(slices: [], day: date(12), calendar: calendar)
        #expect(scale.startHour == 8 && scale.endHour == 23)
        #expect(scale.position(of: date(8)) == 0)
        #expect(scale.position(of: date(23)) == 1)
        #expect(scale.position(of: date(15, 30)) == 0.5)
        #expect(scale.position(of: date(3)) < 0)
    }

    @Test func growsForEarlyAndLateSessions() {
        let midnight = calendar.date(byAdding: .day, value: 1, to: date(0))!
        let scale = TimelineScale(slices: [slice(date(5, 40), date(6)), slice(date(22), midnight)],
                                  day: date(12), calendar: calendar)
        #expect(scale.startHour == 5 && scale.endHour == 24)
        #expect(scale.position(of: midnight) == 1)
    }
}
