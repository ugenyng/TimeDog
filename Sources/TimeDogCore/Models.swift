import Foundation

public struct Project: Codable, Identifiable, Hashable {
    public var id: UUID
    public var name: String
    public var colorHex: String

    public init(id: UUID = UUID(), name: String, colorHex: String) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
    }
}

/// A finished session.
public struct TimeEntry: Codable, Identifiable, Equatable {
    public var id: UUID
    public var task: String
    public var projectID: UUID?
    public var start: Date
    public var end: Date

    public init(id: UUID = UUID(), task: String, projectID: UUID?, start: Date, end: Date) {
        self.id = id
        self.task = task
        self.projectID = projectID
        self.start = start
        self.end = end
    }
}

/// The session that is being timed right now.
public struct RunningSession: Codable, Equatable {
    public var task: String
    public var projectID: UUID?
    public var start: Date

    public init(task: String, projectID: UUID?, start: Date) {
        self.task = task
        self.projectID = projectID
        self.start = start
    }
}

/// The part of a session that falls inside one calendar day.
/// A session that crosses midnight produces one slice on each day.
public struct DaySlice: Identifiable, Equatable {
    /// The entry this slice comes from, or `nil` for the running session.
    public var entryID: UUID?
    public var task: String
    public var projectID: UUID?
    public var start: Date
    public var end: Date

    public var id: String { entryID?.uuidString ?? "running" }
    public var isRunning: Bool { entryID == nil }
    public var duration: TimeInterval { end.timeIntervalSince(start) }
}

public struct ProjectTotal: Identifiable, Equatable {
    public var projectID: UUID?
    public var duration: TimeInterval

    public var id: String { projectID?.uuidString ?? "none" }
}
