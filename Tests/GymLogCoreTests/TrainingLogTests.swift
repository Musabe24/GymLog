import Foundation
import XCTest
@testable import GymLogCore

final class TrainingLogTests: XCTestCase {
    func testExerciseIsReusedAndPreviousWorkoutCanBeCopied() throws {
        var log = TrainingLog()
        log.start()
        try log.record(named: "  Bein   Presse  ", measurement: .strength(kg: 50, reps: 10))
        try log.record(named: "bein presse", measurement: .strength(kg: 55, reps: 8))
        try log.finish()
        let exercise = try XCTUnwrap(log.exercises.first)
        XCTAssertEqual(exercise.name, "Bein Presse")
        XCTAssertEqual(log.exercises.count, 1)
        XCTAssertEqual(log.previousEntries(for: exercise.id).count, 2)
        XCTAssertEqual(log.progress(for: exercise).map(\.value), [55])
        log.start()
        try log.record(named: "Bein Presse", measurement: .strength(kg: 60, reps: 8))
        XCTAssertEqual(log.progress(for: exercise).map(\.value), [55])
        try log.finish()
        XCTAssertEqual(log.progress(for: exercise).map(\.value), [55, 60])
        XCTAssertEqual(log.previousEntries(for: exercise.id).first?.measurement, .strength(kg: 60, reps: 8))
    }

    func testCardioUsesDistanceAndHasSeparateExerciseIdentity() throws {
        var log = TrainingLog()
        log.start()
        try log.record(named: "Station", measurement: .strength(kg: 20, reps: 6))
        try log.record(named: "Station", measurement: .treadmill(minutes: 8, km: 1.0, incline: 2))
        try log.record(named: "Station", measurement: .treadmill(minutes: 4, km: 0.6, incline: nil))
        try log.finish()
        let treadmill = try XCTUnwrap(log.exercise(named: "Station", kind: .treadmill))
        XCTAssertEqual(log.exercises.count, 2)
        XCTAssertEqual(log.progress(for: treadmill)[0].value, 1.6, accuracy: 0.0001)
    }

    func testInvalidMeasurementsAndEmptyWorkoutsAreRejected() throws {
        var log = TrainingLog()
        XCTAssertThrowsError(try log.record(named: "Dips", measurement: .strength(kg: 0, reps: 4)))
        log.start()
        XCTAssertThrowsError(try log.finish())
        XCTAssertThrowsError(try log.record(named: "Dips", measurement: .strength(kg: -.infinity, reps: 4)))
        XCTAssertThrowsError(try log.record(named: "Lauf", measurement: .treadmill(minutes: 0, km: 1, incline: nil)))
        XCTAssertThrowsError(try log.record(named: "Lauf", measurement: .treadmill(minutes: 5, km: 1, incline: .nan)))
        XCTAssertThrowsError(try log.record(named: "  ", measurement: .strength(kg: 0, reps: 4)))
        XCTAssertTrue(log.exercises.isEmpty)
        log.discardEmptyWorkout()
        XCTAssertNil(log.activeWorkout)
    }

    func testActiveWorkoutPersistsAndCanBeCorrected() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = LogFile(url: directory.appendingPathComponent("training.json"))
        XCTAssertEqual(try file.load(), TrainingLog())
        var log = TrainingLog()
        log.start()
        let first = try XCTUnwrap(log.activeWorkout?.id)
        log.start()
        XCTAssertEqual(log.activeWorkout?.id, first)
        try log.record(named: "Klimmzug", measurement: .strength(kg: 0, reps: 4))
        try file.save(log)
        var reopened = try file.load()
        XCTAssertEqual(log, reopened)
        reopened.removeEntry(try XCTUnwrap(reopened.activeWorkout?.entries.first?.id))
        XCTAssertTrue(reopened.activeWorkout?.entries.isEmpty == true)
    }

    func testUnreadableFileIsNotTreatedAsEmpty() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let broken = Data("{invalid".utf8)
        try broken.write(to: url)
        XCTAssertThrowsError(try LogFile(url: url).load())
        XCTAssertEqual(try Data(contentsOf: url), broken)
    }

    func testPreviousSkipsUnrelatedWorkouts() throws {
        var log = TrainingLog()
        log.start()
        try log.record(named: "Rudern", measurement: .strength(kg: 25, reps: 14))
        try log.finish(at: Date(timeIntervalSince1970: 0))
        log.start()
        try log.record(named: "Laufen", measurement: .treadmill(minutes: 6, km: 1, incline: nil))
        try log.finish(at: Date(timeIntervalSince1970: 86400 * 21))
        let rowing = try XCTUnwrap(log.exercise(named: "Rudern", kind: .strength))
        XCTAssertEqual(log.previousEntries(for: rowing.id).first?.measurement, .strength(kg: 25, reps: 14))
        XCTAssertEqual(log.trainingCountThisWeek(at: Date(timeIntervalSince1970: 86400 * 21)), 1)
    }
}
