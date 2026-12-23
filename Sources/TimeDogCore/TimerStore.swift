import Combine
import Foundation

/// Holds all sessions and projects, and writes every change to one JSON file.
public final class TimerStore: ObservableObject {
    public enum StorageIssue: Equatable {
        /// The data file could not be read. It was kept under this file name and a new one was started.
        case unreadableFileKept(String)
        /// The last change exists only in memory.
        case saveFailed
    }

    @Published public private(set) var entries: [TimeEntry] = []
    @Published public private(set) var projects: [Project] = []
    @Published public private(set) var running: RunningSession?
    @Published public private(set) var storageIssue: StorageIssue?
    /// The moment the UI shows. `refresh()` moves it forward.
    @Published public private(set) var tick: Date

    public let fileURL: URL
    private let calendar: Calendar
    private let now: () -> Date
    /// False when an unreadable file could not be moved aside, so that it is never overwritten.
    private var canWrite = true

    public init(fileURL: URL = TimerStore.defaultFileURL(),
                calendar: Calendar = .autoupdatingCurrent,
                now: @escaping () -> Date = Date.init) {
        self.fileURL = fileURL
        self.calendar = calendar
        self.now = now
        self.tick = now()
        load()
    }

    /// `~/Library/Application Support/TimeDog/data.json`, or `$TIMEDOG_DATA_DIR/data.json` when that is set.
    public static func defaultFileURL(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> URL {
        let directory: URL
        if let custom = environment["TIMEDOG_DATA_DIR"], !custom.isEmpty {
            directory = URL(fileURLWithPath: custom, isDirectory: true)
        } else {
            directory = FileManager.default
                .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("TimeDog", isDirectory: true)
        }
        return directory.appendingPathComponent("data.json")
    }

    // MARK: - Timer

    public func refresh() {
        tick = now()
    }

    public func start(task: String, projectID: UUID?) {
        guard running == nil else { return }
        refresh()
        running = RunningSession(task: task.trimmingCharacters(in: .whitespacesAndNewlines),
                                 projectID: project(for: projectID)?.id,
                                 start: tick)
        save()
    }

    @discardableResult
    public func stop() -> TimeEntry? {
        guard let session = running else { return nil }
        refresh()
        // The clock can move backwards, for example after a time sync.
        let entry = TimeEntry(task: session.task, projectID: session.projectID,
                              start: session.start, end: max(session.start, tick))
        entries.append(entry)
        running = nil
        save()
        return entry
    }

    /// Moves the start of the running session. It never goes past the current time.
    public func adjustRunningStart(byMinutes delta: Int) {
        guard let session = running else { return }
        refresh()
        running?.start = min(session.start.addingTimeInterval(TimeInterval(delta * 60)), tick)
        save()
    }

    public func setRunningProject(_ projectID: UUID?) {
        guard running != nil else { return }
        running?.projectID = project(for: projectID)?.id
        save()
    }

    public var runningElapsed: TimeInterval {
        guard let session = running else { return 0 }
        return max(0, tick.timeIntervalSince(session.start))
    }

    // MARK: - Entries and projects

    public func deleteEntry(id: UUID) {
        entries.removeAll { $0.id == id }
        save()
    }

    @discardableResult
    public func addProject(name: String, colorHex: String) -> Project? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        let project = Project(name: name, colorHex: colorHex)
        projects.append(project)
        save()
        return project
    }

    /// Removes a project. Its sessions stay, without a project.
    public func deleteProject(id: UUID) {
        projects.removeAll { $0.id == id }
        for index in entries.indices where entries[index].projectID == id {
            entries[index].projectID = nil
        }
        if running?.projectID == id { running?.projectID = nil }
        save()
    }

    public func project(for id: UUID?) -> Project? {
        guard let id else { return nil }
        return projects.first { $0.id == id }
    }

    // MARK: - Today

    /// Today's part of every session, newest first, including the running one.
    public var todaySlices: [DaySlice] {
        guard let day = calendar.dateInterval(of: .day, for: tick) else { return [] }
        var slices = entries.compactMap {
            slice(entryID: $0.id, task: $0.task, projectID: $0.projectID, from: $0.start, to: $0.end, in: day)
        }
        if let session = running,
           let live = slice(entryID: nil, task: session.task, projectID: session.projectID,
                            from: session.start, to: max(session.start, tick), in: day) {
            slices.append(live)
        }
        return slices.sorted { ($0.isRunning ? 1 : 0, $0.start) > ($1.isRunning ? 1 : 0, $1.start) }
    }

    public var todayTotal: TimeInterval {
        todaySlices.reduce(0) { $0 + $1.duration }
    }

    /// Today's time per project, largest first. Sessions without a project share one `nil` row.
    public var todayTotals: [ProjectTotal] {
        Dictionary(grouping: todaySlices, by: \.projectID)
            .map { ProjectTotal(projectID: $0.key, duration: $0.value.reduce(0) { $0 + $1.duration }) }
            .sorted { ($0.duration, $0.id) > ($1.duration, $1.id) }
    }

    private func slice(entryID: UUID?, task: String, projectID: UUID?,
                       from start: Date, to end: Date, in day: DateInterval) -> DaySlice? {
        let startsToday = start >= day.start && start < day.end
        let runsIntoToday = start < day.start && end > day.start
        guard startsToday || runsIntoToday else { return nil }
        return DaySlice(entryID: entryID, task: task, projectID: projectID,
                        start: max(start, day.start), end: min(end, day.end))
    }

    // MARK: - Storage

    private struct FileContents: Codable {
        var entries: [TimeEntry]
        var projects: [Project]
        var running: RunningSession?
    }

    private func save() {
        guard canWrite else {
            storageIssue = .saveFailed
            return
        }
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            let contents = FileContents(entries: entries, projects: projects, running: running)
            // Atomic, so a crash in the middle of a write cannot damage the existing file.
            try JSONEncoder().encode(contents).write(to: fileURL, options: .atomic)
            if storageIssue == .saveFailed { storageIssue = nil }
        } catch {
            storageIssue = .saveFailed
        }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            projects = Self.starterProjects
            return
        }
        do {
            let contents = try JSONDecoder().decode(FileContents.self, from: Data(contentsOf: fileURL))
            entries = contents.entries
            projects = contents.projects
            running = contents.running
        } catch {
            keepUnreadableFile()
            projects = Self.starterProjects
        }
    }

    private func keepUnreadableFile() {
        let name = "data-unreadable-\(Int(now().timeIntervalSince1970)).json"
        let backup = fileURL.deletingLastPathComponent().appendingPathComponent(name)
        do {
            try FileManager.default.moveItem(at: fileURL, to: backup)
            storageIssue = .unreadableFileKept(name)
        } catch {
            canWrite = false
            storageIssue = .saveFailed
        }
    }

    private static var starterProjects: [Project] {
        [
            Project(name: "Personal", colorHex: "#7C7CFF"),
            Project(name: "Work", colorHex: "#FF5A1F"),
            Project(name: "Design", colorHex: "#34C759"),
        ]
    }
}
