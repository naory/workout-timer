import SwiftUI
import WorkoutCore

@main
struct WorkoutTimerIOSApp: App {
    var body: some Scene {
        WindowGroup {
            SampleWorkoutView()
        }
    }
}

/// Lists `Workout.sample` so this target is actually linked against WorkoutCore.
private struct SampleWorkoutView: View {
    private let workout = Workout.sample

    private var totalDuration: String {
        DurationFormat.format(Timeline.build(workout).totalDuration)
    }

    var body: some View {
        List {
            VStack(alignment: .leading, spacing: 4) {
                Text(workout.name)
                Text(totalDuration)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
    }
}
