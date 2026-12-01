#if os(iOS)
import SwiftUI
import WorkoutCore

/// iPhone root: the saved workouts, an editor per workout, settings, and the full-screen timer.
public struct WorkoutsScreen: View {
    @Bindable var store: WorkoutStore

    @State private var path: [Workout.ID] = []
    @State private var pendingDelete: Workout.ID?
    @State private var showSettings = false
    @State private var run: RunController?
    @State private var sound: SoundPlayer?

    public init(store: WorkoutStore) {
        self.store = store
    }

    public var body: some View {
        NavigationStack(path: $path) {
            List {
                ForEach(store.workouts) { workout in
                    NavigationLink(value: workout.id) {
                        row(workout)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) { pendingDelete = workout.id } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        Button { store.duplicate(workout.id) } label: {
                            Label("Duplicate", systemImage: "plus.square.on.square")
                        }
                        .tint(.blue)
                    }
                    .contextMenu {
                        Button { start(workout) } label: { Label("Start", systemImage: "play.fill") }
                        Button { store.duplicate(workout.id) } label: {
                            Label("Duplicate", systemImage: "plus.square.on.square")
                        }
                        Button(role: .destructive) { pendingDelete = workout.id } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
                .onMove(perform: store.move)
            }
            .overlay {
                if store.workouts.isEmpty {
                    ContentUnavailableView("No workouts", systemImage: "figure.run",
                                           description: Text("Tap + to create one."))
                }
            }
            .navigationTitle("Workouts")
            .navigationDestination(for: Workout.ID.self) { id in
                if let binding = store.binding(for: id) {
                    WorkoutEditorScreen(workout: binding, onStart: start)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showSettings = true } label: { Label("Settings", systemImage: "gearshape") }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    EditButton()
                    Button { path.append(store.add()) } label: { Label("New workout", systemImage: "plus") }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let error = store.saveError {
                    Text(error)
                        .font(.callout)
                        .padding(8)
                        .frame(maxWidth: .infinity)
                        .background(.red.opacity(0.2))
                }
            }
        }
        .confirmationDialog(
            "Delete this workout?",
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let id = pendingDelete {
                    path.removeAll { $0 == id }
                    store.delete(id)
                }
                pendingDelete = nil
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsScreen()
        }
        .fullScreenCover(isPresented: Binding(get: { run != nil }, set: { if !$0 { run = nil } })) {
            if let run {
                TimerView(run: run, onClose: { self.run = nil })
                    .statusBarHidden()
            }
        }
    }

    private func row(_ workout: Workout) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(workout.name.isEmpty ? "Untitled" : workout.name)
                Text(DurationFormat.format(Timeline.build(workout).totalDuration))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button { start(workout) } label: {
                Image(systemName: "play.circle.fill")
                    .font(.title)
                    .accessibilityLabel("Start \(workout.name)")
            }
            .buttonStyle(.borderless)
        }
    }

    private func start(_ workout: Workout) {
        store.saveNow()
        let player = sound ?? SoundPlayer()
        sound = player
        let controller = RunController(workout: workout.normalized(), sound: player)
        run = controller
        controller.start()
    }
}

/// Edits one workout: name, then one section per set (times, repeats, exercises).
struct WorkoutEditorScreen: View {
    @Binding var workout: Workout
    let onStart: (Workout) -> Void

    @State private var setPendingDelete: WorkoutSet.ID?

    var body: some View {
        Form {
            Section {
                TextField("Workout name", text: $workout.name)
                    .font(.title3.bold())
                LabeledContent("Total", value: DurationFormat.format(Timeline.build(workout).totalDuration))
                    .monospacedDigit()
            }

            ForEach(Array(workout.sets.enumerated()), id: \.element.id) { offset, set in
                SetSection(
                    set: setBinding(set.id, fallback: set),
                    number: offset + 1,
                    canMoveUp: offset > 0,
                    canMoveDown: offset < workout.sets.count - 1,
                    canDelete: workout.sets.count > 1,
                    onMove: { moveSet(set.id, by: $0) },
                    onDuplicate: { duplicateSet(set.id) },
                    onDelete: { setPendingDelete = set.id }
                )
            }

            Section {
                Button(action: addSet) {
                    Label("Add set", systemImage: "plus.rectangle.on.rectangle")
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(workout.name.isEmpty ? "Untitled" : workout.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { EditButton() }
            ToolbarItem(placement: .bottomBar) {
                Button {
                    onStart(workout.normalized())
                } label: {
                    Label("Start workout", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
        .confirmationDialog(
            "Delete this set?",
            isPresented: Binding(get: { setPendingDelete != nil }, set: { if !$0 { setPendingDelete = nil } }),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let id = setPendingDelete, workout.sets.count > 1 {
                    workout.sets.removeAll { $0.id == id }
                }
                setPendingDelete = nil
            }
        }
    }

    private func setBinding(_ id: WorkoutSet.ID, fallback: WorkoutSet) -> Binding<WorkoutSet> {
        Binding(
            get: { workout.sets.first { $0.id == id } ?? fallback },
            set: { new in workout.sets.update(id: id) { $0 = new } }
        )
    }

    private func addSet() {
        let last = workout.sets.last
        workout.sets.append(WorkoutSet.makeDefault(
            name: "Set \(workout.sets.count + 1)",
            workSeconds: last?.workSeconds ?? 30,
            restSeconds: last?.restSeconds ?? 30))
    }

    private func duplicateSet(_ id: WorkoutSet.ID) {
        guard let i = workout.sets.firstIndex(where: { $0.id == id }) else { return }
        var copy = workout.sets[i]
        copy.id = UUID()
        copy.exercises = copy.exercises.map { Exercise(name: $0.name) }
        workout.sets.insert(copy, at: i + 1)
    }

    private func moveSet(_ id: WorkoutSet.ID, by delta: Int) {
        guard let i = workout.sets.firstIndex(where: { $0.id == id }) else { return }
        let j = i + delta
        guard workout.sets.indices.contains(j) else { return }
        workout.sets.swapAt(i, j)
    }
}

/// One set as a form section. Rows are addressed by id, never by index (see the Mac SetEditorView).
private struct SetSection: View {
    @Binding var set: WorkoutSet
    let number: Int
    let canMoveUp: Bool
    let canMoveDown: Bool
    let canDelete: Bool
    let onMove: (Int) -> Void
    let onDuplicate: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Section {
            TextField("Set name", text: $set.name)
            DurationField(title: "Work", seconds: $set.workSeconds)
            DurationField(title: "Rest", seconds: $set.restSeconds)
            Stepper(value: $set.repeats, in: Limits.repeats) {
                HStack {
                    Text("Repeat").foregroundStyle(.secondary)
                    Spacer()
                    Text("×\(set.repeats)").monospacedDigit()
                }
            }

            ForEach(Array(set.exercises.enumerated()), id: \.element.id) { offset, exercise in
                HStack {
                    Text("Round \(offset + 1)")
                        .foregroundStyle(.secondary)
                        .frame(width: 76, alignment: .leading)
                    TextField("Exercise \(offset + 1)", text: nameBinding(exercise.id))
                }
                .deleteDisabled(set.exercises.count <= 1)
            }
            .onDelete { offsets in
                guard set.exercises.count - offsets.count >= 1 else { return }
                set.exercises.remove(atOffsets: offsets)
            }
            .onMove { set.exercises.move(fromOffsets: $0, toOffset: $1) }

            Button {
                set.exercises.append(Exercise(name: ""))
            } label: {
                Label("Add exercise", systemImage: "plus")
            }
        } header: {
            HStack {
                Text("Set \(number)")
                Spacer()
                Menu {
                    Button { onMove(-1) } label: { Label("Move up", systemImage: "arrow.up") }
                        .disabled(!canMoveUp)
                    Button { onMove(1) } label: { Label("Move down", systemImage: "arrow.down") }
                        .disabled(!canMoveDown)
                    Button(action: onDuplicate) { Label("Duplicate set", systemImage: "plus.square.on.square") }
                    Button(role: .destructive, action: onDelete) { Label("Delete set", systemImage: "trash") }
                        .disabled(!canDelete)
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.body)
                        .accessibilityLabel("Set \(number) actions")
                }
            }
        }
    }

    private func nameBinding(_ id: Exercise.ID) -> Binding<String> {
        Binding(
            get: { set.exercises.first { $0.id == id }?.name ?? "" },
            set: { new in set.exercises.update(id: id) { $0.name = new } }
        )
    }
}

private struct SettingsScreen: View {
    @AppStorage(SoundPlayer.speakKey) private var speakGetReady = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Toggle("Speak “Get ready” with the exercise name", isOn: $speakGetReady)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
#endif
