import Foundation
import Observation
import WorkoutCore

/// Drives a TimerEngine from a 20 Hz UI timer and plays its cues. Runs a snapshot of the workout.
@MainActor @Observable
public final class RunController {
    public let workout: Workout
    public private(set) var status: TimerEngine.Status

    @ObservationIgnored private var engine: TimerEngine
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private let sound: SoundPlayer
    @ObservationIgnored private let keepAwake = KeepAwake()

    public init(workout: Workout, sound: SoundPlayer) {
        self.workout = workout
        self.sound = sound
        self.engine = TimerEngine(segments: Timeline.build(workout))
        self.status = engine.status(at: Date())
    }

    public var segment: Segment { engine.segments[status.segmentIndex] }
    public var totalDuration: Double { engine.totalDuration }
    public var progress: Double { totalDuration > 0 ? 1 - status.totalRemaining / totalDuration : 1 }

    public func start() {
        engine.start(at: Date())
        let t = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        setAwake(true)
        tick()
    }

    public func togglePause() {
        let now = Date()
        if status.isPaused {
            engine.resume(at: now)
            setAwake(true)
        } else {
            engine.pause(at: now)
            setAwake(false)
        }
        tick()
    }

    public func skipForward() {
        engine.skipForward(at: Date())
        tick()
    }

    public func skipBackward() {
        engine.skipBackward(at: Date())
        tick()
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
        setAwake(false)
        sound.stopAll()
    }

    /// Screen on and (on iPhone) app kept running in the background, so cues play while locked.
    private func setAwake(_ on: Bool) {
        if on { keepAwake.begin() } else { keepAwake.end() }
        sound.keepAlive(on)
    }

    private func tick() {
        let now = Date()
        for cue in engine.dueCues(at: now) {
            sound.play(cue.kind)
        }
        status = engine.status(at: now)
        if status.isFinished {
            timer?.invalidate()
            timer = nil
            setAwake(false)
        }
    }
}
