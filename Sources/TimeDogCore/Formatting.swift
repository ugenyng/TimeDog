import Foundation

public struct DurationUnits {
    public var hour: String
    public var minute: String
    public var second: String

    public init(hour: String = "h", minute: String = "m", second: String = "s") {
        self.hour = hour
        self.minute = minute
        self.second = second
    }
}

public enum DurationFormat {
    private static func parts(_ interval: TimeInterval) -> (h: Int, m: Int, s: Int) {
        let total = max(0, Int(interval))
        return (total / 3600, total % 3600 / 60, total % 60)
    }

    /// "1h 05m", "45m" or "12s".
    public static func short(_ interval: TimeInterval, units: DurationUnits = DurationUnits()) -> String {
        let (h, m, s) = parts(interval)
        if h > 0 { return "\(h)\(units.hour) " + String(format: "%02d", m) + units.minute }
        if m > 0 { return "\(m)\(units.minute)" }
        return "\(s)\(units.second)"
    }

    /// Hours and minutes for the large digits, and seconds for the small ones: ("1:05", "09").
    public static func timer(_ interval: TimeInterval) -> (main: String, seconds: String) {
        let (h, m, s) = parts(interval)
        return (String(format: "%d:%02d", h, m), String(format: "%02d", s))
    }

    /// "1:05:09", or "5:09" under an hour.
    public static func menuBar(_ interval: TimeInterval) -> String {
        let (h, m, s) = parts(interval)
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }
}

public enum HexColor {
    /// Red, green and blue from 0 to 1, or `nil` when the text is not a "#RRGGBB" color.
    public static func components(_ hex: String) -> (red: Double, green: Double, blue: Double)? {
        let digits = hex.hasPrefix("#") ? hex.dropFirst() : Substring(hex)
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return nil }
        return (Double(value >> 16 & 0xFF) / 255, Double(value >> 8 & 0xFF) / 255, Double(value & 0xFF) / 255)
    }
}
