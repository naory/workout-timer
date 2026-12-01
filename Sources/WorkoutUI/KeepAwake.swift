import Foundation
#if os(iOS)
import UIKit
#endif

/// Prevents the display from sleeping while active. Idempotent begin/end.
@MainActor
final class KeepAwake {
    #if os(iOS)
    private var active = false

    func begin() {
        guard !active else { return }
        active = true
        UIApplication.shared.isIdleTimerDisabled = true
    }

    func end() {
        guard active else { return }
        active = false
        UIApplication.shared.isIdleTimerDisabled = false
    }
    #else
    private var activity: NSObjectProtocol?

    func begin() {
        guard activity == nil else { return }
        activity = ProcessInfo.processInfo.beginActivity(
            options: [.idleDisplaySleepDisabled, .userInitiated],
            reason: "Workout timer running")
    }

    func end() {
        guard let activity else { return }
        ProcessInfo.processInfo.endActivity(activity)
        self.activity = nil
    }
    #endif
}
