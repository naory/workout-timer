import SwiftUI
import WorkoutCore
import WorkoutUI

@main
struct WorkoutTimerIOSApp: App {
    var body: some Scene {
        WindowGroup {
            WorkoutListView()
        }
    }
}

/// Lists the built-in workouts and runs one full screen. (No editing or saved workouts on iPhone yet.)
private struct WorkoutListView: View {
    private let workouts = [Workout.kettlebell, Workout.sample]

    @State private var run: RunController?
    @State private var sound: SoundPlayer?

    var body: some View {
        NavigationStack {
            List(workouts) { workout in
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(workout.name)
                        Text(DurationFormat.format(Timeline.build(workout).totalDuration))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        start(workout)
                    } label: {
                        Label("Start", systemImage: "play.fill")
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .navigationTitle("Workouts")
        }
        .fullScreenCover(isPresented: Binding(get: { run != nil }, set: { if !$0 { run = nil } })) {
            if let run {
                TimerView(run: run, onClose: { self.run = nil })
                    .statusBarHidden()
            }
        }
    }

    private func start(_ workout: Workout) {
        let player = sound ?? SoundPlayer()
        sound = player
        let controller = RunController(workout: workout, sound: player)
        run = controller
        controller.start()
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
