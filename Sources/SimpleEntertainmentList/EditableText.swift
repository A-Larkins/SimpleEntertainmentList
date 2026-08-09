import SwiftUI

/// Text that turns into a field in place — click it and type. Enter or clicking
/// away keeps the change, Escape drops it.
struct EditableText<Display: View>: View {
    @Binding var isEditing: Bool
    let text: String
    let font: Font
    let onCommit: (String) -> Void
    @ViewBuilder let display: () -> Display

    @State private var draft: String = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        Group {
            if isEditing {
                TextField("", text: $draft)
                    .textFieldStyle(.plain)
                    .font(font)
                    .focused($isFocused)
                    .onSubmit(commit)
                    .onExitCommand(perform: cancel)
                    .onAppear {
                        draft = text
                        isFocused = true
                    }
                    .onChange(of: isFocused) { _, focused in
                        if !focused { commit() }
                    }
            } else {
                display()
                    .contentShape(Rectangle())
                    .onTapGesture { isEditing = true }
            }
        }
    }

    private func commit() {
        // Escape already closed the field; the focus loss that follows shouldn't save.
        guard isEditing else { return }
        isEditing = false
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != text else { return }
        onCommit(trimmed)
    }

    private func cancel() {
        isEditing = false
    }
}
