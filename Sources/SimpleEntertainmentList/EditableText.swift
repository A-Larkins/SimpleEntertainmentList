import SwiftUI

/// Text that turns into a field in place — one click anywhere on the line and
/// you're typing. Enter or clicking away keeps the change, Escape drops it.
///
/// The tappable area stretches across the row rather than hugging the glyphs, so
/// hitting it doesn't take aim; hovering tints it and swaps in an I-beam so it
/// reads as editable before you click.
struct EditableText<Display: View>: View {
    @Binding var isEditing: Bool
    let text: String
    let font: Font
    /// Tags can legitimately be cleared to nothing; a title can't.
    var allowsEmpty: Bool = false
    /// Tags to finish as you type. Empty for a title, which is nobody's to guess.
    var completions: [String] = []
    let onCommit: (String) -> Void
    @ViewBuilder let display: () -> Display

    @State private var draft: String = ""
    @State private var isHovering = false
    @FocusState private var isFocused: Bool

    var body: some View {
        Group {
            if isEditing {
                TextField("", text: $draft)
                    .textFieldStyle(.plain)
                    .font(font)
                    .tagCompletion(text: $draft, choices: completions, font: font)
                    .focused($isFocused)
                    .onSubmit(commit)
                    .onExitCommand(perform: cancel)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(Theme.accentSoft)
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .strokeBorder(Theme.accent.opacity(0.5), lineWidth: 1)
                            )
                    )
                    .onAppear {
                        draft = text
                        isFocused = true
                    }
                    .onChange(of: isFocused) { _, focused in
                        if !focused { commit() }
                    }
            } else {
                Button {
                    isEditing = true
                } label: {
                    display()
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(isHovering ? Theme.accentSoft.opacity(0.7) : .clear)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 5))
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    isHovering = hovering
                    // The pointer is the clearest "you can type here" hint there is.
                    if hovering { NSCursor.iBeam.push() } else { NSCursor.pop() }
                }
                .onDisappear {
                    if isHovering {
                        isHovering = false
                        NSCursor.pop()
                    }
                }
            }
        }
    }

    private func commit() {
        // Escape already closed the field; the focus loss that follows shouldn't save.
        guard isEditing else { return }
        isEditing = false
        let resolved = TagCompletion.accepting(draft, in: completions)
        let trimmed = resolved.trimmingCharacters(in: .whitespacesAndNewlines)
        guard allowsEmpty || !trimmed.isEmpty else { return }
        guard trimmed != text else { return }
        onCommit(trimmed)
    }

    private func cancel() {
        isEditing = false
    }
}
