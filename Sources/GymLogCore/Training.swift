import Foundation

public enum ExerciseKind: String, Codable, Hashable, CaseIterable, Identifiable {
    case strength, treadmill
    public var id: String { rawValue }
    public var title: String { self == .strength ? "Kraft" : "Laufband" }
    public var icon: String { self == .strength ? "dumbbell" : "figure.run" }
}

public enum TrainingError: LocalizedError {
    case invalidName, invalidStrength, invalidTreadmill, noWorkout, emptyWorkout
    public var errorDescription: String? {
        switch self {
        case .invalidName: "Gib einen Übungsnamen mit höchstens 80 Zeichen ein."
        case .invalidStrength: "Gib 0–1.000 kg und 1–500 Wiederholungen ein."
        case .invalidTreadmill: "Gib eine Dauer größer als 0 und höchstens 1.440 min, 0–200 km und optional 0–40 % Steigung ein."
        case .noWorkout: "Starte zuerst ein Training."
        case .emptyWorkout: "Erfasse mindestens einen Satz oder Lauf."
        }
    }
}

public struct Exercise: Codable, Equatable, Identifiable {
    public let id: UUID
    public let name: String
    public let kind: ExerciseKind
}

public enum Measurement: Codable, Equatable {
    case strength(kg: Double, reps: Int)
    case treadmill(minutes: Double, km: Double, incline: Double?)

    public var kind: ExerciseKind {
        switch self { case .strength: .strength; case .treadmill: .treadmill }
    }

    public func validate() throws {
        switch self {
        case let .strength(kg, reps):
            guard (0...1000).contains(kg), (1...500).contains(reps) else { throw TrainingError.invalidStrength }
        case let .treadmill(minutes, km, incline):
            guard minutes > 0, minutes <= 1440, (0...200).contains(km),
                  incline.map({ (0...40).contains($0) }) ?? true
            else { throw TrainingError.invalidTreadmill }
        }
    }

    public var summary: String {
        switch self {
        case let .strength(kg, reps):
            return "\(kg.formatted(.number.precision(.fractionLength(0...2)))) kg × \(reps) Wdh."
        case let .treadmill(minutes, km, incline):
            let f = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0...2))
            let base = "\(minutes.formatted(f)) min · \(km.formatted(f)) km"
            return incline.map { base + " · \($0.formatted(f)) % Steigung" } ?? base
        }
    }
}

public struct TrainingEntry: Codable, Equatable, Identifiable {
    public let id: UUID
    public let exerciseID: UUID
    public let measurement: Measurement
}

public struct Workout: Codable, Equatable, Identifiable {
    public let id: UUID
    public let startedAt: Date
    public fileprivate(set) var finishedAt: Date?
    public fileprivate(set) var entries: [TrainingEntry]
}

public struct ProgressPoint: Identifiable {
    public let id: UUID
    public let date: Date
    public let value: Double
}

public struct TrainingLog: Codable, Equatable {
    public private(set) var exercises: [Exercise] = []
    public private(set) var workouts: [Workout] = []
    public private(set) var activeWorkout: Workout?
    public init() {}

    public mutating func start(at date: Date = .now) {
        guard activeWorkout == nil else { return }
        activeWorkout = Workout(id: UUID(), startedAt: date, entries: [])
    }

    public mutating func record(named name: String, measurement: Measurement) throws {
        guard activeWorkout != nil else { throw TrainingError.noWorkout }
        try measurement.validate()
        let clean = name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard !clean.isEmpty, clean.count <= 80 else { throw TrainingError.invalidName }
        let exercise: Exercise
        if let match = self.exercise(named: clean, kind: measurement.kind) {
            exercise = match
        } else {
            exercise = Exercise(id: UUID(), name: clean, kind: measurement.kind)
            exercises.append(exercise)
        }
        activeWorkout?.entries.append(TrainingEntry(id: UUID(), exerciseID: exercise.id, measurement: measurement))
    }

    public mutating func removeEntry(_ id: UUID) {
        activeWorkout?.entries.removeAll { $0.id == id }
    }

    public mutating func finish(at date: Date = .now) throws {
        guard var workout = activeWorkout else { throw TrainingError.noWorkout }
        guard !workout.entries.isEmpty else { throw TrainingError.emptyWorkout }
        workout.finishedAt = date
        workouts.insert(workout, at: 0)
        activeWorkout = nil
    }

    public mutating func discardEmptyWorkout() {
        if activeWorkout?.entries.isEmpty == true { activeWorkout = nil }
    }

    public func exercise(named name: String, kind: ExerciseKind) -> Exercise? {
        let clean = name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return exercises.first {
            $0.kind == kind && $0.name.compare(clean, options: [.caseInsensitive], locale: Locale(identifier: "de_DE")) == .orderedSame
        }
    }

    public func previousEntries(for id: UUID) -> [TrainingEntry] {
        workouts.lazy.map { $0.entries.filter { $0.exerciseID == id } }
            .first { !$0.isEmpty } ?? []
    }

    public func progress(for exercise: Exercise) -> [ProgressPoint] {
        workouts.reversed().compactMap { workout in
            let values = workout.entries.filter { $0.exerciseID == exercise.id }.map(\.measurement)
            let value: Double
            switch exercise.kind {
            case .strength:
                guard let best = values.compactMap({ item -> Double? in
                    if case let .strength(kg, _) = item { return kg }
                    return nil
                }).max() else { return nil }
                value = best
            case .treadmill:
                guard !values.isEmpty else { return nil }
                value = values.reduce(0) { total, item in
                    if case let .treadmill(_, km, _) = item { return total + km }
                    return total
                }
            }
            return ProgressPoint(id: workout.id, date: workout.finishedAt ?? workout.startedAt, value: value)
        }
    }

    public func trainingCountThisWeek(at date: Date = .now, calendar: Calendar = .current) -> Int {
        workouts.filter { calendar.isDate($0.finishedAt ?? $0.startedAt, equalTo: date, toGranularity: .weekOfYear) }.count
    }
}

public struct LogFile {
    public let url: URL
    public init(url: URL) { self.url = url }

    public func load() throws -> TrainingLog {
        do { return try JSONDecoder().decode(TrainingLog.self, from: Data(contentsOf: url)) }
        catch let error as CocoaError where error.code == .fileReadNoSuchFile { return TrainingLog() }
    }

    public func save(_ log: TrainingLog) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(log).write(to: url, options: .atomic)
    }
}
