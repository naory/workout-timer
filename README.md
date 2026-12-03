<p align="center">
  <img src="Resources/icon-1024.png" alt="Workout Timer app icon" width="160">
</p>

# Workout Timer

I was looking for a simple subscription-free timer app for my workout routines and since I couldn't find one I decided to build one ;)

A Mac interval timer for structured workouts: sets of named rounds, per-set work/rest times and
repeat counts, a big colour-coded countdown (red = work, green = rest) and audio cues.

<p align="center">
  <img src="docs/screenshots/timer.png" alt="Timer screen during a work round: set 1/2, round 2/3, Push-ups, 30 seconds in red" width="720">
</p>

## Features

**Build your workouts**
- Workouts are made of **sets**; each set is a list of **rounds**, one named exercise per round
- Each set has its own **work time**, **rest time** and **repeat count**, so later sets can get harder
  (e.g. 30s/30s → 40s/20s → 45s/15s)
- Add, delete, reorder and duplicate workouts, sets and exercises
- Times accept `45` or `1:30`; invalid input is reverted, out-of-range values are clamped;
  the − / + buttons step to the next multiple of 5 (1 → 5 → 10)
- Total workout duration is calculated as you edit
- Auto-saves every change; a damaged save file is set aside, never overwritten

**Run them**
- Big countdown: **red** digits while working, **green** while resting, amber for the 10 s lead-in
- Shows the current **set**, **round** and **exercise**, plus the next exercise, repetition and time left
- Audio cues:
  - a chime and spoken "Get ready – *exercise*" 10 s before each work period
  - 3 beeps in the last 3 seconds before work starts
  - a long, higher beep the moment work starts
  - a long beep when work ends and rest begins
- Pause/resume, skip forward/back, stop, with keyboard shortcuts
- Keeps the display awake while a workout runs
- Accurate timing: driven by the clock, not by counting ticks, so it never drifts

**No strings attached**
- No subscription, no account, no ads, no tracking: your workouts stay on your Mac

## Build & run

```sh
scripts/build-app.sh          # builds build/WorkoutTimer.app
open build/WorkoutTimer.app   # or drag it into /Applications
swift run WorkoutTimer        # quick debug run
swift test                    # core logic tests
```

You can also open `Package.swift` in Xcode.

The iPhone app is a separate Xcode project. See **iPhone (free Apple ID)** below.

## iPhone (free Apple ID)

`App/iOS` is a small SwiftUI app that links the shared `WorkoutCore` package product (the `WorkoutCore` and `WorkoutUI` modules). Open `App/WorkoutTimer.xcodeproj` (it is already generated; you do not need XcodeGen). Signing stays automatic. Your Team ID goes in `App/Config/Local.xcconfig`, which is gitignored, so it never lands in the repo.

1. Xcode → Settings → Accounts → + → Apple ID → sign in. A "Naor Yuval (Personal Team)" appears.
2. Copy the Team ID into `App/Config/Local.xcconfig` as `DEVELOPMENT_TEAM = XXXXXXXXXX` (copy from `App/Config/Local.xcconfig.example`), or pick the team in the target's Signing & Capabilities. Keep Automatically manage signing on. If Xcode says the bundle ID is taken, override `PRODUCT_BUNDLE_IDENTIFIER` with a suffix in `Local.xcconfig` (`Shared.xcconfig` includes that file last, so the override wins).
3. Connect the iPhone by USB (Wi-Fi pairing works after the first time) and tap Trust on the phone.
4. On the iPhone: Settings → Privacy & Security → Developer Mode → on → restart → confirm.
5. Open `App/WorkoutTimer.xcodeproj`, pick the iPhone as the run destination, then Run.
6. First launch only: iPhone Settings → General → VPN & Device Management → trust the developer app.
7. Every 7 days the app stops launching; re-run from Xcode. Workout data survives the re-sign as long as the app isn't deleted.

The iPhone app has the same features as the Mac: workouts are saved on the phone (first launch starts with **Kettlebell** and **Sample HIIT**), and you can add, edit, duplicate, delete and reorder workouts, sets and exercises. ▶ opens the same full-screen timer with the same audio cues, and Settings turns the spoken "Get ready" off. Cues use the `.playback` audio category, so they play with the silent switch on and mix with music, and the screen stays awake while a workout runs. If you lock the phone or switch apps mid-workout, the timer and cues keep going: the app uses the audio background mode and loops silence while a workout runs (`App/iOS/Info.plist` is generated from `App/project.yml`).

### Decided for later phases

Documented only. None of this is in the P0 app:

- Auto-pause on audio interruption (phone calls).
- With Do Not Disturb the call doesn't interrupt the audio session, so the workout doesn't pause (confirm on a device; the app won't read Focus state).
- Spoken "Get ready" is on by default, with a setting to turn it off.
- The working app name is "Circuitry: Workout Timer" (no rename yet).

## Keys while the timer runs
Space pause/resume · ← previous · → next · Esc stop

## Data
Workouts are saved to `~/Library/Application Support/WorkoutTimer/workouts.json`.
If that file is ever unreadable it is renamed to `workouts.corrupt-<time>.json` rather than overwritten.

## Layout
- `Sources/WorkoutCore` — model, timeline, timer engine, cue schedule, persistence (no UI; reusable on iPhone)
- `Sources/WorkoutUI` — timer screen, run controller, sound player and keep-awake, shared by Mac and iPhone
- `Sources/WorkoutTimer` — SwiftUI Mac app
- `Sources/WorkoutUI/iOS` — iPhone screens: workout list, editor, settings
- `App/iOS` — iPhone app entry point and app icon (`Assets.xcassets`, rendered with `swift scripts/make-icon.swift --ios App/iOS/Assets.xcassets/AppIcon.appiconset/icon-1024.png`)
- `App/project.yml` — XcodeGen spec; `App/WorkoutTimer.xcodeproj` is generated from it and checked in
- `Tests/WorkoutCoreTests` — Swift Testing suite
