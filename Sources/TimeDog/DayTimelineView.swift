import SwiftUI
import TimeDogCore

/// The bar with today's sessions as colored blocks.
struct DayTimelineView: View {
    @EnvironmentObject private var store: TimerStore

    var body: some View {
        let slices = store.todaySlices
        let scale = TimelineScale(slices: slices, day: store.tick)

        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Style.well)
                    .frame(height: 30)

                ForEach(slices) { slice in
                    let left = scale.position(of: slice.start) * width
                    let right = scale.position(of: slice.end) * width
                    let blockWidth = max(4, right - left)
                    RoundedRectangle(cornerRadius: min(5, blockWidth / 2))
                        .fill(Color(hex: store.project(for: slice.projectID)?.colorHex ?? ""))
                        .frame(width: blockWidth, height: 22)
                        .offset(x: min(left, width - blockWidth), y: 4)
                }

                let nowPosition = scale.position(of: store.tick)
                if (0...1).contains(nowPosition) {
                    Capsule()
                        .fill(.white)
                        .frame(width: 2, height: 34)
                        .offset(x: nowPosition * width - 1, y: -2)
                }

                ForEach(Array(stride(from: scale.startHour + scale.startHour % 2, through: scale.endHour, by: 2)), id: \.self) { hour in
                    Text(verbatim: "\(hour)")
                        .font(.system(size: 9))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .fixedSize()
                        .frame(width: 20)
                        .offset(x: scale.position(ofHour: Double(hour)) * width - 10, y: 35)
                }
            }
        }
        .frame(height: 48)
        .padding(.horizontal, 6)
        .accessibilityHidden(true)
    }
}
