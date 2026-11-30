import Foundation
import Testing
@testable import WorkoutCore

private func cues(rest: Int, work: Int = 20) -> [Cue] {
    Cues.schedule(Timeline.build(makeWorkout([(["X"], 2, work, rest)])))
}
private func times(_ cs: [Cue], _ match: (CueKind) -> Bool) -> [Double] {
    cs.filter { match($0.kind) }.map(\.time)
}
private let isBeep: @Sendable (CueKind) -> Bool = { $0 == .beep }
private let isStart: @Sendable (CueKind) -> Bool = { $0 == .startBeep }
private let isLong: @Sendable (CueKind) -> Bool = { $0 == .longBeep }
private let isReady: @Sendable (CueKind) -> Bool = { if case .getReady = $0 { true } else { false } }

private func segment(_ phase: Phase, _ start: Int, _ duration: Int, _ name: String) -> Segment {
    Segment(
        phase: phase, start: start, duration: duration,
        exerciseName: name, nextExerciseName: nil,
        setIndex: 0, setCount: 1, setName: "S",
        repetition: 0, repeatCount: 1,
        roundIndex: 0, roundCount: 1)
}

private let t0 = Date(timeIntervalSince1970: 0)
private func basicEngine() -> TimerEngine {
    TimerEngine(segments: Timeline.build(makeWorkout([(["X"], 2, 20, 15)])))
}

@Suite struct CueTests {
    @Test func cuesBasic() {
        let c = cues(rest: 15)
        #expect(times(c, isReady) == [0, 35])
        #expect(times(c, isBeep) == [7, 8, 9, 42, 43, 44])
        #expect(times(c, isStart) == [10, 45])
        #expect(times(c, isLong) == [30, 65])
        #expect(c.first?.kind == .getReady(exercise: "X"))
        #expect(c.map(\.time) == c.map(\.time).sorted())
    }

    @Test func cuesShortRest() {
        let c = cues(rest: 6)
        #expect(times(c, isReady) == [0, 31])
        #expect(times(c, isBeep) == [7, 8, 9, 33, 34, 35])
        #expect(times(c, isStart) == [10, 36])
    }

    @Test func cuesTinyRest() {
        let c = cues(rest: 4)
        #expect(times(c, isReady) == [0])
        #expect(times(c, isBeep) == [7, 8, 9, 31, 32, 33])
        #expect(times(c, isStart) == [10, 34])
    }

    @Test func cuesTwoSecondRest() {
        let c = cues(rest: 2)
        #expect(times(c, isReady) == [0])
        #expect(times(c, isBeep) == [7, 8, 9, 30, 31])
        #expect(times(c, isStart) == [10, 32])
    }

    @Test func cuesShortWork() {
        // Work is 2 s, shorter than the 3 s countdown. With a 10 s rest the countdown
        // stays in the previous segment, the start beep is at work start, and the long
        // beep is at work end. Those three never share a second or repeat.
        let c = cues(rest: 10, work: 2)
        #expect(c == [
            Cue(time: 0, kind: .getReady(exercise: "X")),
            Cue(time: 7, kind: .beep),
            Cue(time: 8, kind: .beep),
            Cue(time: 9, kind: .beep),
            Cue(time: 10, kind: .startBeep),
            Cue(time: 12, kind: .longBeep),
            Cue(time: 13, kind: .getReady(exercise: "X")),
            Cue(time: 19, kind: .beep),
            Cue(time: 20, kind: .beep),
            Cue(time: 21, kind: .beep),
            Cue(time: 22, kind: .startBeep),
            Cue(time: 24, kind: .longBeep),
        ])
        let phaseCues = c.filter { $0.kind == .beep || $0.kind == .startBeep || $0.kind == .longBeep }
        #expect(Set(phaseCues.map(\.time)).count == phaseCues.count)
    }

    @Test func startBeepAtTimeZero() {
        // No lead-in: the first work starts at t=0, so its get-ready would land on the
        // start beep and is dropped. The later get-ready is still rest-start + 1.
        let c = Cues.schedule([
            segment(.work, 0, 20, "X"),
            segment(.rest, 20, 10, "Y"),
            segment(.work, 30, 20, "Y"),
        ])
        #expect(times(c, isStart) == [0, 30])
        #expect(times(c, isReady) == [21])
        #expect(times(c, isBeep) == [27, 28, 29])
        #expect(times(c, isLong) == [20, 50])
        #expect(Set(times(c, isReady)).isDisjoint(with: times(c, isStart)))
    }

    @Test func zeroRestEmitsStartBeepNotLongBeep() {
        // Get-ready, two works with a rest between them, then a zero-rest pair.
        let withRestGap = Cues.schedule([
            segment(.getReady, 0, 10, "A"),
            segment(.work, 10, 20, "A"),
            segment(.rest, 30, 10, "B"),
            segment(.work, 40, 20, "B"),
            segment(.rest, 60, 0, "C"),
            segment(.work, 60, 20, "C"),
        ])
        #expect(withRestGap == [
            Cue(time: 0, kind: .getReady(exercise: "A")),
            Cue(time: 7, kind: .beep),
            Cue(time: 8, kind: .beep),
            Cue(time: 9, kind: .beep),
            Cue(time: 10, kind: .startBeep),
            Cue(time: 30, kind: .longBeep),
            Cue(time: 31, kind: .getReady(exercise: "B")),
            Cue(time: 37, kind: .beep),
            Cue(time: 38, kind: .beep),
            Cue(time: 39, kind: .beep),
            Cue(time: 40, kind: .startBeep),
            Cue(time: 60, kind: .startBeep),
            Cue(time: 80, kind: .longBeep),
        ])

        // Same collision when the timeline has no rest segment at all.
        let backToBack = Cues.schedule([
            segment(.work, 0, 20, "A"),
            segment(.work, 20, 20, "B"),
        ])
        #expect(backToBack.filter { $0.time == 20 }.map(\.kind) == [.startBeep])
        #expect(times(backToBack, isStart) == [0, 20])
        #expect(times(backToBack, isLong) == [40])
        #expect(Set(times(backToBack, isReady)).isDisjoint(with: times(backToBack, isStart)))
    }
}

@Suite struct EngineTests {
    @Test func notStartedIsAtZero() {
        let e = basicEngine()
        #expect(e.elapsed(at: t0 + 100) == 0)
        #expect(e.status(at: t0).segmentIndex == 0)
    }

    @Test func statusAtTime() {
        var e = basicEngine()
        e.start(at: t0)
        let s = e.status(at: t0 + 12)
        #expect(s.segmentIndex == 1)
        #expect(s.remainingInSegment == 18)
        #expect(s.totalRemaining == 53)
        #expect(!s.isFinished && !s.isPaused)
    }

    @Test func pauseFreezesTimeAndCues() {
        var e = basicEngine()
        e.start(at: t0)
        #expect(e.dueCues(at: t0) == [Cue(time: 0, kind: .getReady(exercise: "X"))])
        e.pause(at: t0 + 5)
        #expect(e.status(at: t0 + 50).isPaused)
        #expect(e.dueCues(at: t0 + 50) == [])
        e.resume(at: t0 + 100)
        let s = e.status(at: t0 + 102)
        #expect(s.segmentIndex == 0 && s.remainingInSegment == 3)
        #expect(e.dueCues(at: t0 + 103.5) == [Cue(time: 7, kind: .beep), Cue(time: 8, kind: .beep)])
        #expect(e.dueCues(at: t0 + 103.5) == [])
    }

    @Test func skipClamps() {
        var e = basicEngine()
        e.start(at: t0)
        _ = e.dueCues(at: t0)
        e.skipBackward(at: t0 + 1)
        #expect(e.elapsed(at: t0 + 1) == 0)
        e.skipForward(at: t0 + 1)
        #expect(e.elapsed(at: t0 + 1) == 10)
        #expect(e.dueCues(at: t0 + 1) == [])  // skipped beeps 7,8,9 are not replayed
        for _ in 0..<10 { e.skipForward(at: t0 + 1) }
        #expect(e.status(at: t0 + 1).isFinished)
        #expect(e.status(at: t0 + 1).segmentIndex == 3)
    }

    @Test func skipBackwardRestartsOrGoesPrevious() {
        var e = basicEngine()
        e.start(at: t0)
        e.skipBackward(at: t0 + 15)          // 5 s into work → restart work
        #expect(e.elapsed(at: t0 + 15) == 10)
        e.skipBackward(at: t0 + 16)          // 1 s into work → previous segment
        #expect(e.elapsed(at: t0 + 16) == 0)
    }

    @Test func skipWhilePausedStaysPaused() {
        var e = basicEngine()
        e.start(at: t0)
        e.pause(at: t0 + 2)
        e.skipForward(at: t0 + 3)
        #expect(e.elapsed(at: t0 + 60) == 10)
        #expect(e.status(at: t0 + 60).isPaused)
    }

    @Test func finishedAtEnd() {
        var e = basicEngine()
        e.start(at: t0)
        let s = e.status(at: t0 + 65 + 50)
        #expect(s.isFinished)
        #expect(s.totalRemaining == 0)
        #expect(s.remainingInSegment == 0)
    }

    @Test func finalLongBeepFires() {
        var e = basicEngine()
        e.start(at: t0)
        _ = e.dueCues(at: t0 + 64)
        #expect(e.dueCues(at: t0 + 200) == [Cue(time: 65, kind: .longBeep)])
    }

    @Test func skipPastWorkStartDoesNotReplayStartBeep() {
        var e = basicEngine()
        e.start(at: t0)
        #expect(e.cues.contains(Cue(time: 10, kind: .startBeep)))
        let beforeSkip = e.dueCues(at: t0 + 9)
        #expect(beforeSkip.contains(Cue(time: 9, kind: .beep)))
        #expect(!beforeSkip.contains(Cue(time: 10, kind: .startBeep)))
        e.skipForward(at: t0 + 9) // land on the work start
        e.skipForward(at: t0 + 9) // rest, past that start
        #expect(e.elapsed(at: t0 + 9) == 30)
        #expect(!e.dueCues(at: t0 + 9).contains(Cue(time: 10, kind: .startBeep)))
    }
}
