import SwiftUI
import TimeDogCore

enum Style {
    static let card = Color(red: 0.16, green: 0.16, blue: 0.17)
    static let row = Color(red: 0.21, green: 0.21, blue: 0.22)
    static let selected = Color(red: 0.33, green: 0.33, blue: 0.35)
    static let well = Color.black.opacity(0.3)
    static let accent = Color(red: 0.42, green: 0.45, blue: 0.98)

    static let palette = ["#7C7CFF", "#FF5A1F", "#34C759", "#FFD60A", "#0A84FF", "#FF6482", "#64D2FF", "#BF5AF2"]
}

extension Color {
    init(hex: String) {
        if let rgb = HexColor.components(hex) {
            self.init(red: rgb.red, green: rgb.green, blue: rgb.blue)
        } else {
            self = .gray
        }
    }
}

func durationText(_ interval: TimeInterval) -> String {
    DurationFormat.short(interval, units: DurationUnits(
        hour: NSLocalizedString("unit.hour", value: "h", comment: "Short unit"),
        minute: NSLocalizedString("unit.minute", value: "m", comment: "Short unit"),
        second: NSLocalizedString("unit.second", value: "s", comment: "Short unit")))
}

func clockText(_ date: Date) -> String {
    date.formatted(date: .omitted, time: .shortened)
}

/// A trash icon that asks for a second click, because a deletion cannot be undone.
struct DeleteButton: View {
    let label: LocalizedStringKey
    let action: () -> Void
    @State private var isArmed = false

    var body: some View {
        Button {
            if isArmed { action() } else { isArmed = true }
        } label: {
            Group {
                if isArmed {
                    Text("Delete?").font(.system(size: 11, weight: .semibold)).foregroundStyle(.red)
                } else {
                    Image(systemName: "trash").font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isArmed ? "Delete?" : label)
        .task(id: isArmed) {
            guard isArmed else { return }
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if !Task.isCancelled { isArmed = false }
        }
    }
}
