import SwiftUI
import TimeDogCore

struct PopoverView: View {
    private enum Tab: CaseIterable {
        case overview, timeline, projects

        var title: LocalizedStringKey {
            switch self {
            case .overview: return "Overview"
            case .timeline: return "Timeline"
            case .projects: return "Projects"
            }
        }
    }

    @EnvironmentObject private var store: TimerStore
    @State private var tab = Tab.timeline
    @State private var taskDraft = ""
    @State private var pickedProjectID: UUID?
    @State private var newProjectName = ""
    @State private var newProjectColor = Style.palette[0]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            timerBlock.frame(height: 60)
            tabBar
            Group {
                switch tab {
                case .overview: overview
                case .timeline: timeline
                case .projects: projects
                }
            }
            .frame(height: 250, alignment: .top)
            footer
        }
        .padding(16)
        .frame(width: 400)
        .background(Style.card)
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
    }

    // MARK: - Header

    private var currentProject: Project? {
        store.project(for: store.running.map(\.projectID) ?? pickedProjectID)
    }

    private func pick(_ id: UUID?) {
        pickedProjectID = id
        store.setRunningProject(id)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(Color(hex: currentProject?.colorHex ?? ""))
                .frame(width: 10, height: 10)
            Menu {
                Button("No project") { pick(nil) }
                ForEach(store.projects) { project in
                    Button(project.name) { pick(project.id) }
                }
            } label: {
                projectName(currentProject).font(.system(size: 14, weight: .semibold))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .accessibilityLabel("Project")

            Spacer()

            if let session = store.running {
                adjustButton("−5", minutes: -5, label: "Start 5 minutes earlier")
                Text("since \(clockText(session.start))")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                adjustButton("+5", minutes: 5, label: "Start 5 minutes later")
            }
        }
        .frame(height: 20)
    }

    private func adjustButton(_ title: String, minutes: Int, label: LocalizedStringKey) -> some View {
        Button { store.adjustRunningStart(byMinutes: minutes) } label: {
            Text(verbatim: title)
                .font(.system(size: 13, weight: .medium))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Style.row, in: RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }

    private func projectName(_ project: Project?) -> Text {
        project.map { Text(verbatim: $0.name) } ?? Text("No project")
    }

    private func taskName(_ task: String) -> Text {
        task.isEmpty ? Text("Untitled") : Text(verbatim: task)
    }

    // MARK: - Timer

    private var timerBlock: some View {
        HStack(alignment: .center, spacing: 12) {
            if let session = store.running {
                let time = DurationFormat.timer(store.runningElapsed)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(verbatim: time.main)
                        .font(.system(size: 52, weight: .bold, design: .rounded))
                    Text(verbatim: time.seconds)
                        .font(.system(size: 20, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                }
                .monospacedDigit()
                .fixedSize()
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 6) {
                    taskName(session.task)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    capsuleButton("Stop", icon: "stop.fill", color: Style.selected) { store.stop() }
                }
            } else {
                TextField("What are you working on?", text: $taskDraft)
                    .textFieldStyle(.plain)
                    .font(.system(size: 20, weight: .medium))
                    .onSubmit(start)
                capsuleButton("Start", icon: "play.fill", color: Style.accent, action: start)
            }
        }
    }

    private func start() {
        store.start(task: taskDraft, projectID: pickedProjectID)
        taskDraft = ""
    }

    private func capsuleButton(_ title: LocalizedStringKey, icon: String, color: Color,
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 14, weight: .semibold))
                .padding(.horizontal, 18)
                .padding(.vertical, 8)
                .background(color, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .fixedSize()
    }

    // MARK: - Tabs

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { item in
                Button { tab = item } label: {
                    Text(item.title)
                        .font(.system(size: 13, weight: tab == item ? .semibold : .regular))
                        .foregroundStyle(tab == item ? .white : .secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(tab == item ? Style.selected : .clear, in: RoundedRectangle(cornerRadius: 8))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == item ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Style.well, in: RoundedRectangle(cornerRadius: 10))
    }

    private func hint(_ text: LocalizedStringKey) -> some View {
        Text(text).font(.system(size: 13)).foregroundStyle(.secondary)
    }

    private func durationLabel(_ interval: TimeInterval) -> some View {
        Text(verbatim: durationText(interval))
            .font(.system(size: 12))
            .monospacedDigit()
            .foregroundStyle(.secondary)
    }

    private func card<Content: View>(highlighted: Bool = false,
                                     @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 10, content: content)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Style.row.opacity(highlighted ? 1 : 0.55), in: RoundedRectangle(cornerRadius: 8))
    }

    private func dot(_ project: Project?) -> some View {
        Circle().fill(Color(hex: project?.colorHex ?? "")).frame(width: 9, height: 9)
    }

    // MARK: - Overview

    private var overview: some View {
        let totals = store.todayTotals
        let longest = max(1, totals.first?.duration ?? 1)

        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if totals.isEmpty {
                    hint("Nothing yet. Start your first timer.")
                }
                ForEach(totals) { total in
                    let project = store.project(for: total.projectID)
                    HStack(spacing: 10) {
                        dot(project)
                        projectName(project)
                            .font(.system(size: 13))
                            .lineLimit(1)
                            .frame(width: 100, alignment: .leading)
                        GeometryReader { geometry in
                            Capsule()
                                .fill(Color(hex: project?.colorHex ?? ""))
                                .frame(width: max(4, geometry.size.width * total.duration / longest))
                        }
                        .frame(height: 8)
                        durationLabel(total.duration).frame(width: 58, alignment: .trailing)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 4)
        }
    }

    // MARK: - Timeline

    private var timeline: some View {
        let slices = store.todaySlices

        return VStack(alignment: .leading, spacing: 8) {
            DayTimelineView()
            if slices.isEmpty {
                hint("No sessions today")
            }
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(slices) { slice in
                        card(highlighted: slice.isRunning) {
                            dot(store.project(for: slice.projectID))
                            Text(verbatim: clockText(slice.start))
                                .font(.system(size: 12))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .frame(width: 62, alignment: .leading)
                            taskName(slice.task)
                                .font(.system(size: 13, weight: slice.isRunning ? .semibold : .regular))
                                .lineLimit(1)
                            Spacer(minLength: 0)
                            durationLabel(slice.duration)
                            if let id = slice.entryID {
                                DeleteButton(label: "Delete session") { store.deleteEntry(id: id) }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Projects

    private var projects: some View {
        let totals = Dictionary(uniqueKeysWithValues: store.todayTotals.map { ($0.projectID, $0.duration) })

        return VStack(alignment: .leading, spacing: 10) {
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(store.projects) { project in
                        card {
                            dot(project)
                            Text(verbatim: project.name).font(.system(size: 13)).lineLimit(1)
                            Spacer(minLength: 0)
                            durationLabel(totals[project.id] ?? 0)
                            DeleteButton(label: "Delete project") { store.deleteProject(id: project.id) }
                        }
                    }
                }
            }
            HStack(spacing: 5) {
                ForEach(Style.palette, id: \.self) { hex in
                    Button { newProjectColor = hex } label: {
                        Circle()
                            .fill(Color(hex: hex))
                            .frame(width: 16, height: 16)
                            .padding(3)
                            .overlay(Circle().stroke(.white, lineWidth: newProjectColor == hex ? 2 : 0))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Color \((Style.palette.firstIndex(of: hex) ?? 0) + 1)")
                    .accessibilityAddTraits(newProjectColor == hex ? .isSelected : [])
                }
            }
            HStack(spacing: 8) {
                TextField("New project", text: $newProjectName)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Style.row, in: RoundedRectangle(cornerRadius: 8))
                    .onSubmit(addProject)
                Button(action: addProject) {
                    Text("Add")
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Style.accent, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func addProject() {
        if store.addProject(name: newProjectName, colorHex: newProjectColor) != nil {
            newProjectName = ""
        }
    }

    // MARK: - Footer

    private var footer: some View {
        HStack(spacing: 6) {
            switch store.storageIssue {
            case .saveFailed:
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
                Text("Could not save. Check the data folder.")
            case .unreadableFileKept(let name):
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
                Text("Old data was unreadable, kept as \(name)")
            case nil:
                Image(systemName: "clock")
                Text("Today tracked \(durationText(store.todayTotal))").monospacedDigit()
            }
            Spacer()
            Button { NSApp.terminate(nil) } label: {
                Image(systemName: "power").contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Quit TimeDog")
            .accessibilityLabel("Quit TimeDog")
        }
        .font(.system(size: 12))
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }
}
