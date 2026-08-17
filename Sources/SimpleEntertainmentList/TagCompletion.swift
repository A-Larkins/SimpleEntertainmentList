import SwiftUI

/// Finishes the tag you're typing: "e" against a saved "ebook" leaves "book"
/// waiting in grey. Only the tag after the last comma is ever completed, so a
/// half-typed third tag doesn't disturb the two already in the field.
enum TagCompletion {
    /// Everything up to and including the last comma, then the bit being typed.
    private static func split(_ text: String) -> (head: String, fragment: String) {
        guard let comma = text.lastIndex(of: ",") else { return ("", text) }
        return (String(text[...comma]), String(text[text.index(after: comma)...]))
    }

    /// The full tag being suggested, if any. Tags already in the field are
    /// skipped — suggesting one you've just typed helps nobody.
    static func match(_ text: String, in choices: [String]) -> String? {
        let (head, fragment) = split(text)
        let spacing = fragment.prefix { $0 == " " }
        let typed = String(fragment.dropFirst(spacing.count))
        // A trailing space means you're done with that tag, not still on it.
        guard !typed.isEmpty, !typed.hasSuffix(" ") else { return nil }
        let taken = Set(Tag.parse(head))
        let lowered = typed.lowercased()
        return choices.first { $0.hasPrefix(lowered) && $0 != lowered && !taken.contains($0) }
    }

    /// The grey part — the match minus what's already been typed.
    static func ghost(_ text: String, in choices: [String]) -> String {
        guard let match = match(text, in: choices) else { return "" }
        let typedCount = split(text).fragment.trimmingCharacters(in: .whitespaces).count
        return String(match.dropFirst(typedCount))
    }

    /// The text with the ghost taken, spacing after the comma left as typed.
    static func accepting(_ text: String, in choices: [String]) -> String {
        guard let match = match(text, in: choices) else { return text }
        let (head, fragment) = split(text)
        return head + fragment.prefix { $0 == " " } + match
    }
}

extension View {
    /// Ghost text sits in the field itself rather than in a dropdown — the answer
    /// appears where you're already looking, and ignoring it costs nothing.
    func tagCompletion(text: Binding<String>, choices: [String], font: Font) -> some View {
        modifier(TagCompletionOverlay(text: text, choices: choices, font: font))
    }
}

private struct TagCompletionOverlay: ViewModifier {
    @Binding var text: String
    let choices: [String]
    let font: Font

    private var ghost: String { TagCompletion.ghost(text, in: choices) }

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .leading) {
                if !ghost.isEmpty {
                    // The typed half is drawn invisibly so the grey half lands
                    // exactly where the caret is.
                    HStack(spacing: 0) {
                        Text(text).foregroundStyle(.clear)
                        Text(ghost).foregroundStyle(.tertiary)
                    }
                    .font(font)
                    .lineLimit(1)
                    .allowsHitTesting(false)
                }
            }
            .onKeyPress(.tab) {
                guard !ghost.isEmpty else { return .ignored }
                text = TagCompletion.accepting(text, in: choices)
                return .handled
            }
    }
}
