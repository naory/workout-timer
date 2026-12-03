import Foundation
import Testing
@testable import WorkoutCore

@Suite struct ModelTests {
    @Test func clampWork() {
        let s = WorkoutSet(name: "S", exercises: [Exercise(name: "A")], repeats: 0, workSeconds: 0, restSeconds: 99999).normalized()
        #expect(s.workSeconds == 1)
        #expect(s.restSeconds == 3600)
        #expect(s.repeats == 1)
    }

    @Test func emptySetGetsExercise() {
        let s = WorkoutSet(name: "S", exercises: [], repeats: 1, workSeconds: 10, restSeconds: 10).normalized()
        #expect(s.exercises.count == 1)
    }

    @Test func emptyWorkoutGetsSet() {
        #expect(Workout(name: "x", sets: []).normalized().sets.count == 1)
    }

    @Test func displayNameFallback() {
        let s = WorkoutSet(name: "S", exercises: [Exercise(name: " Squats "), Exercise(name: "  ")], repeats: 1, workSeconds: 10, restSeconds: 10)
        #expect(s.displayName(ofExerciseAt: 0) == "Squats")
        #expect(s.displayName(ofExerciseAt: 1) == "Exercise 2")
    }

    @Test func codableRoundTrip() throws {
        let w = Workout.sample
        let data = try JSONEncoder().encode(w)
        #expect(try JSONDecoder().decode(Workout.self, from: data) == w)
    }

    @Test func sampleShape() {
        let w = Workout.sample
        #expect(w.sets.count == 2)
        #expect(w.sets[0].exercises.map(\.name) == ["Squats", "Push-ups", "Plank"])
        #expect(w.sets[1].workSeconds == 40 && w.sets[1].restSeconds == 20)
    }

    @Test func updateMissingIdIsNoOp() {
        var sets = Workout.sample.sets
        let before = sets
        sets.update(id: UUID()) { $0.name = "changed" }
        #expect(sets == before)
    }

    @Test func updateExistingId() {
        var sets = Workout.sample.sets
        sets.update(id: sets[1].id) { $0.name = "changed" }
        #expect(sets[1].name == "changed")
    }
}

@Suite struct StepTests {
    private func up(_ v: Int) -> Int { Limits.step(v, by: 5, up: true, in: Limits.seconds) }
    private func down(_ v: Int) -> Int { Limits.step(v, by: 5, up: false, in: Limits.seconds) }

    @Test func upSnapsToNextMultiple() {
        #expect(up(1) == 5)
        #expect(up(5) == 10)
        #expect(up(6) == 10)
        #expect(up(11) == 15)
    }
    @Test func downSnapsToPreviousMultiple() {
        #expect(down(11) == 10)
        #expect(down(10) == 5)
        #expect(down(6) == 5)
        #expect(down(5) == 1)
        #expect(down(3) == 1)
        #expect(down(1) == 1)
    }
    @Test func clampsAtTop() {
        #expect(up(3598) == 3600)
        #expect(up(3600) == 3600)
        #expect(down(3600) == 3595)
    }
}
