#if os(macOS)
import AppKit
#else
import UIKit
#endif
import Observation
import SwiftUI
import WorkoutCore

/// Owns the workout list and persists it shortly after every change.
@MainActor @Observable
public final class WorkoutStore {
    public var workouts: [Workout] {
        didSet { scheduleSave() }
    }
    public private(set) var saveError: String?

    @ObservationIgnored private let file: WorkoutFile
    @ObservationIgnored private var saveTask: Task<Void, Never>?

    /// `firstLaunch` replaces the built-in sample when no save file exists yet.
    public init(file: WorkoutFile = WorkoutFile(url: WorkoutFile.defaultURL), firstLaunch: [Workout]? = nil) {
        self.file = file
        if let firstLaunch, !FileManager.default.fileExists(atPath: file.url.path) {
            self.workouts = firstLaunch
        } else {
            self.workouts = file.load()
        }
        #if os(macOS)
        let flushNotifications = [NSApplication.willTerminateNotification]
        #else
        // iOS apps are usually killed from the background without a terminate notification.
        let flushNotifications = [UIApplication.didEnterBackgroundNotification, UIApplication.willTerminateNotification]
        #endif
        for name in flushNotifications {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.saveNow() }
            }
        }
    }

    @discardableResult
    public func add() -> Workout.ID {
        let w = Workout(name: "New Workout", sets: [WorkoutSet.makeDefault()])
        workouts.append(w)
        return w.id
    }

    @discardableResult
    public func duplicate(_ id: Workout.ID) -> Workout.ID? {
        guard let i = workouts.firstIndex(where: { $0.id == id }) else { return nil }
        var copy = workouts[i]
        copy.id = UUID()
        copy.name += " copy"
        copy.sets = copy.sets.map { set in
            var s = set
            s.id = UUID()
            s.exercises = s.exercises.map { Exercise(name: $0.name) }
            return s
        }
        workouts.insert(copy, at: i + 1)
        return copy.id
    }

    public func delete(_ id: Workout.ID) {
        workouts.removeAll { $0.id == id }
    }

    public func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        workouts.move(fromOffsets: source, toOffset: destination)
    }

    /// A binding that stays safe if the workout disappears: reads fall back to the last value, writes are dropped.
    public func binding(for id: Workout.ID) -> Binding<Workout>? {
        guard let current = workouts.first(where: { $0.id == id }) else { return nil }
        return Binding(
            get: { [weak self] in self?.workouts.first(where: { $0.id == id }) ?? current },
            set: { [weak self] new in self?.workouts.update(id: id) { $0 = new } }
        )
    }

    public func saveNow() {
        saveTask?.cancel()
        saveTask = nil
        do {
            try file.save(workouts)
            saveError = nil
        } catch {
            saveError = "Couldn't save workouts: \(error.localizedDescription)"
        }
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }
}
