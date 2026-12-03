import SwiftUI
import WorkoutCore

/// Edits a duration in seconds. Accepts "45" or "1:30"; invalid text reverts, values are clamped.
public struct DurationField: View {
    let title: String
    @Binding var seconds: Int

    public init(title: String, seconds: Binding<Int>) {
        self.title = title
        self._seconds = seconds
    }

    @State private var text = ""
    @FocusState private var focused: Bool

    public var body: some View {
        HStack(spacing: 4) {
            Text(title).foregroundStyle(.secondary)
            TextField(title, text: $text)
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .frame(width: 56)
                #if os(iOS)
                .keyboardType(.numbersAndPunctuation)
                .submitLabel(.done)
                #endif
                .focused($focused)
                .onSubmit(commit)
                .onChange(of: focused) { _, isFocused in
                    if !isFocused { commit() }
                }
            Stepper(title) {
                seconds = Limits.step(seconds, by: 5, up: true, in: Limits.seconds)
            } onDecrement: {
                seconds = Limits.step(seconds, by: 5, up: false, in: Limits.seconds)
            }
            .labelsHidden()
        }
        .onAppear { text = DurationFormat.format(seconds) }
        // Write every valid keystroke through, so Start (⌘↩) or Quit never miss an uncommitted edit.
        .onChange(of: text) { _, new in
            if let value = DurationFormat.parse(new), value != seconds { seconds = value }
        }
        // Reformat only when the change didn't come from the text being typed (e.g. the stepper).
        .onChange(of: seconds) { _, new in
            if DurationFormat.parse(text) != new { text = DurationFormat.format(new) }
        }
    }

    private func commit() {
        if let value = DurationFormat.parse(text) {
            seconds = value
        }
        text = DurationFormat.format(seconds)
    }
}
