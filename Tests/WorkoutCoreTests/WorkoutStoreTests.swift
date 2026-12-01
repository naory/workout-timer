import Foundation
import Testing
import WorkoutCore
@testable import WorkoutUI

@MainActor @Suite struct WorkoutStoreTests {
    private func tempFile() -> WorkoutFile {
        WorkoutFile(url: FileManager.default.temporaryDirectory
            .appendingPathComponent("WorkoutStoreTests-\(UUID().uuidString)/workouts.json"))
    }
    private let seed = [Workout(name: "Seed", sets: [WorkoutSet.makeDefault()])]

    @Test func firstLaunchUsedWhenNoFile() {
        let store = WorkoutStore(file: tempFile(), firstLaunch: seed)
        #expect(store.workouts.map(\.name) == ["Seed"])
    }

    @Test func existingFileWinsOverFirstLaunch() throws {
        let file = tempFile()
        try file.save([Workout(name: "Mine", sets: [WorkoutSet.makeDefault()])])
        let store = WorkoutStore(file: file, firstLaunch: seed)
        #expect(store.workouts.map(\.name) == ["Mine"])
    }

    @Test func emptySavedListStaysEmpty() throws {
        let file = tempFile()
        try file.save([])
        #expect(WorkoutStore(file: file, firstLaunch: seed).workouts.isEmpty)
    }

    @Test func moveReorders() {
        let store = WorkoutStore(file: tempFile(), firstLaunch: [
            Workout(name: "A", sets: []), Workout(name: "B", sets: []), Workout(name: "C", sets: []),
        ])
        store.move(fromOffsets: IndexSet(integer: 2), toOffset: 0)
        #expect(store.workouts.map(\.name) == ["C", "A", "B"])
    }
}
