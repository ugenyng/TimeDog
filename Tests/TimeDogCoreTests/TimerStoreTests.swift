import Foundation
import Testing
@testable import TimeDogCore

/// A store with its own temporary folder and a clock that the test controls.
private final class Fixture {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("TimeDogTests-\(UUID().uuidString)", isDirectory: true)
    var date: Date
    let calendar: Calendar

    init(_ time: String = "2026-03-10 10:00") {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        self.calendar = calendar
        date = Self.date(time)
    }

    deinit { try? FileManager.default.removeItem(at: directory) }

    var fileURL: URL { directory.appendingPathComponent("data.json") }

    func makeStore() -> TimerStore {
        TimerStore(fileURL: fileURL, calendar: calendar, now: { self.date })
    }

    func advance(minutes: Double) { date += minutes * 60 }

    static func date(_ text: String) -> Date {
        try! Date(text.replacingOccurrences(of: " ", with: "T") + ":00Z", strategy: .iso8601)
    }
}

@Suite struct TimingTests {
    @Test func countsElapsedTimeAndStoresItOnStop() throws {
        let fixture = Fixture()
        let store = fixture.makeStore()
        store.start(task: "  Write docs ", projectID: store.projects[0].id)
        fixture.advance(minutes: 25)
        store.refresh()
        #expect(store.runningElapsed == 25 * 60)

        let entry = try #require(store.stop())
        #expect(entry.task == "Write docs")
        #expect(entry.projectID == store.projects[0].id)
        #expect(entry.end.timeIntervalSince(entry.start) == 25 * 60)
        #expect(store.running == nil)
        #expect(store.todayTotal == 25 * 60)
    }

    @Test func secondStartDoesNotReplaceTheRunningSession() {
        let store = Fixture().makeStore()
        store.start(task: "First", projectID: nil)
        store.start(task: "Second", projectID: nil)
        #expect(store.running?.task == "First")
    }

    @Test func stopWithoutASessionDoesNothing() {
        let store = Fixture().makeStore()
        #expect(store.stop() == nil)
        #expect(store.entries.isEmpty)
    }

    @Test func clockMovingBackwardsNeverGivesNegativeTime() throws {
        let fixture = Fixture()
        let store = fixture.makeStore()
        store.start(task: "Task", projectID: nil)
        fixture.advance(minutes: -10)
        store.refresh()
        #expect(store.runningElapsed == 0)
        #expect(store.todayTotal == 0)
        let entry = try #require(store.stop())
        #expect(entry.end == entry.start)
    }
}

@Suite struct StartAdjustmentTests {
    @Test func earlierStartAddsTimeAndKeepsRunning() {
        let fixture = Fixture()
        let store = fixture.makeStore()
        store.start(task: "Task", projectID: nil)
        fixture.advance(minutes: 10)
        store.adjustRunningStart(byMinutes: -5)
        #expect(store.runningElapsed == 15 * 60)
        #expect(store.running?.start == Fixture.date("2026-03-10 09:55"))
    }

    @Test func laterStartRemovesTime() {
        let fixture = Fixture()
        let store = fixture.makeStore()
        store.start(task: "Task", projectID: nil)
        fixture.advance(minutes: 12)
        store.adjustRunningStart(byMinutes: 5)
        #expect(store.runningElapsed == 7 * 60)
    }

    @Test func startNeverMovesIntoTheFuture() throws {
        let fixture = Fixture()
        let store = fixture.makeStore()
        store.start(task: "Task", projectID: nil)
        fixture.advance(minutes: 2)
        store.adjustRunningStart(byMinutes: 5)
        #expect(store.running?.start == fixture.date)
        fixture.advance(minutes: 3)
        #expect(try #require(store.stop()).end.timeIntervalSince(fixture.date) == 0)
        #expect(store.todayTotal == 3 * 60)
    }
}

@Suite struct PersistenceTests {
    @Test func everythingSurvivesARestart() throws {
        let fixture = Fixture()
        let first = fixture.makeStore()
        let project = try #require(first.addProject(name: "Client", colorHex: "#0A84FF"))
        first.start(task: "Done", projectID: project.id)
        fixture.advance(minutes: 30)
        first.stop()
        first.start(task: "Still going", projectID: project.id)
        first.adjustRunningStart(byMinutes: -5)

        fixture.advance(minutes: 60)
        let second = fixture.makeStore()
        #expect(second.entries == first.entries)
        #expect(second.projects == first.projects)
        #expect(second.running == first.running)
        // Time spent while the app was closed counts too.
        #expect(second.runningElapsed == 65 * 60)
        #expect(second.storageIssue == nil)
    }

    @Test func readsFilesWrittenByVersion1_0() throws {
        let fixture = Fixture("2026-03-10 12:00")
        let start = Fixture.date("2026-03-10 09:00").timeIntervalSinceReferenceDate
        let project = "6F1B2C3D-0000-4000-8000-000000000001"
        try FileManager.default.createDirectory(at: fixture.directory, withIntermediateDirectories: true)
        try Data("""
        {"entries":[{"id":"6F1B2C3D-0000-4000-8000-000000000002","task":"Old","projectID":"\(project)",
        "start":\(start),"end":\(start + 3600)}],
        "projects":[{"id":"\(project)","name":"Work","colorHex":"#FF5A1F"}],
        "running":{"task":"Live","start":\(start + 7200)}}
        """.utf8).write(to: fixture.fileURL)

        let store = fixture.makeStore()
        #expect(store.entries.first?.task == "Old")
        #expect(store.project(for: store.entries.first?.projectID)?.name == "Work")
        #expect(store.runningElapsed == 3600)
        #expect(store.todayTotal == 7200)
    }

    @Test func unreadableFileIsKeptNotOverwritten() throws {
        let fixture = Fixture()
        try FileManager.default.createDirectory(at: fixture.directory, withIntermediateDirectories: true)
        let damaged = Data("{ not json".utf8)
        try damaged.write(to: fixture.fileURL)

        let store = fixture.makeStore()
        guard case .unreadableFileKept(let name) = store.storageIssue else {
            Issue.record("Expected a storage issue")
            return
        }
        store.start(task: "New", projectID: nil)
        #expect(try Data(contentsOf: fixture.directory.appendingPathComponent(name)) == damaged)
        #expect(fixture.makeStore().running?.task == "New")
    }

    @Test func failedSaveIsReported() throws {
        let fixture = Fixture()
        // A file where the data folder should be makes every write fail.
        try Data().write(to: fixture.directory)
        let store = fixture.makeStore()
        store.start(task: "Task", projectID: nil)
        #expect(store.storageIssue == .saveFailed)
    }

    @Test func dataFolderCanBeOverridden() {
        #expect(TimerStore.defaultFileURL(environment: ["TIMEDOG_DATA_DIR": "/tmp/dog"]).path == "/tmp/dog/data.json")
        #expect(TimerStore.defaultFileURL(environment: [:]).path
            .hasSuffix("Library/Application Support/TimeDog/data.json"))
    }
}

@Suite struct TodayTests {
    @Test func sessionAcrossMidnightIsSplitBetweenDays() throws {
        let fixture = Fixture("2026-03-10 23:30")
        let store = fixture.makeStore()
        store.start(task: "Night shift", projectID: nil)
        fixture.advance(minutes: 75)
        store.refresh()
        #expect(store.todayTotal == 45 * 60)
        store.stop()
        #expect(store.todayTotal == 45 * 60)
        #expect(store.todaySlices.first?.start == Fixture.date("2026-03-11 00:00"))
        #expect(store.entries.first?.start == Fixture.date("2026-03-10 23:30"))
    }

    @Test func yesterdayIsNotCounted() {
        let fixture = Fixture()
        let store = fixture.makeStore()
        store.start(task: "Task", projectID: nil)
        fixture.advance(minutes: 10)
        store.stop()
        fixture.advance(minutes: 24 * 60)
        store.refresh()
        #expect(store.todaySlices.isEmpty)
        #expect(store.entries.count == 1)
    }

    @Test func projectTotalsIncludeTheRunningSessionAndAddUp() {
        let fixture = Fixture()
        let store = fixture.makeStore()
        let (a, b) = (store.projects[0].id, store.projects[1].id)
        for (project, minutes) in [(a, 20.0), (b, 50), (a, 15)] {
            store.start(task: "Task", projectID: project)
            fixture.advance(minutes: minutes)
            store.stop()
        }
        store.start(task: "Live", projectID: a)
        fixture.advance(minutes: 25)
        store.refresh()
        #expect(store.todayTotals == [ProjectTotal(projectID: a, duration: 3600),
                                      ProjectTotal(projectID: b, duration: 3000)])
        #expect(store.todayTotal == 6600)
        #expect(store.todaySlices.first?.isRunning == true)
    }
}

@Suite struct ProjectTests {
    @Test func deletingAProjectKeepsItsSessions() {
        let fixture = Fixture()
        let store = fixture.makeStore()
        let id = store.projects[0].id
        store.start(task: "Done", projectID: id)
        store.stop()
        store.start(task: "Live", projectID: id)
        store.deleteProject(id: id)
        #expect(store.entries.count == 1)
        #expect(store.entries[0].projectID == nil)
        #expect(store.running?.projectID == nil)
        #expect(store.running?.task == "Live")
    }

    @Test func runningSessionCanChangeProject() {
        let store = Fixture().makeStore()
        store.start(task: "Task", projectID: nil)
        store.setRunningProject(store.projects[1].id)
        #expect(store.running?.projectID == store.projects[1].id)
        store.setRunningProject(UUID())
        #expect(store.running?.projectID == nil)
    }

    @Test func blankNamesAreRejected() {
        let store = Fixture().makeStore()
        let count = store.projects.count
        #expect(store.addProject(name: "  ", colorHex: "#000000") == nil)
        #expect(store.projects.count == count)
    }
}
