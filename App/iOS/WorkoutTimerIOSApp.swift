import SwiftUI
import WorkoutCore
import WorkoutUI

@main
struct WorkoutTimerIOSApp: App {
    // First launch on a phone starts with the Kettlebell workout and the sample.
    @State private var store = WorkoutStore(firstLaunch: [.kettlebell, .sample])

    var body: some Scene {
        WindowGroup {
            WorkoutsScreen(store: store)
        }
    }
}

private extension Workout {
    /// Copied from the Mac app's "Kettlebell" workout.
    static var kettlebell: Workout {
        let circuit = [
            "Kettlebell Swing", "Kettlebell Gobblet Squats", "Kettlebell Swing & Catch", "Kettlebell Press",
            "Kettlebell Side Swing", "Kettlebell Lift", "Kettlebell Overhead Swing", "Kettlebell Hailows",
            "Kettlebell Chest Press", "Leg Ups",
        ]
        return Workout(name: "Kettlebell", sets: [
            WorkoutSet(name: "Set 1", exercises: circuit.map { Exercise(name: $0) },
                       repeats: 3, workSeconds: 30, restSeconds: 60),
            WorkoutSet(name: "Set 2", exercises: [Exercise(name: "Kettlebell Farmer's Walk")],
                       repeats: 2, workSeconds: 90, restSeconds: 10),
        ])
    }
}
