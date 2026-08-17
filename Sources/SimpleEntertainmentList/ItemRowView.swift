import SwiftUI

/// One row per thing on the list. Every item works the same way: a title, any
/// tags you feel like giving it, and — only if you want to get specific — parts
/// underneath for episode numbers, chapters, or whatever else.
struct ItemRowView: View {
    @ObservedObject var store: Store
    let item: Item

    @State private var isHovering = false
    @State private var isEditingTitle = false
    @State private var isEditingTags = false
    @State private var newPartLabel: String = ""
    @State private var showsDoneParts = false
    @State private var isAddingPart = false
    @FocusState private var isPartFieldFocused: Bool

    /// The add field is summoned by the + on the title line, never parked under
    /// every item waiting to be used.
    private var showsPartsArea: Bool {
        !item.isFinished && (!item.parts.isEmpty || isAddingPart)
    }

    private var showsTagLine: Bool {
        isHovering || !item.tags.isEmpty || isEditingTags
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            titleLine

            if showsTagLine {
                tagLine
            }

            if showsPartsArea {
                partsArea
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .contentShape(Rectangle())
        .onHover { isHovering = $0 }
    }

    private var titleLine: some View {
        HStack(spacing: 8) {
            Button {
                store.toggleFinished(item)
            } label: {
                Image(systemName: item.isFinished ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.isFinished ? Theme.accent : .secondary)
            }
            .buttonStyle(.plain)
            .help(item.isFinished ? "Move back to the list" : "Mark finished")

            EditableText(
                isEditing: $isEditingTitle,
                text: item.title,
                font: .system(size: 17, weight: .medium),
                onCommit: { store.rename(item, title: $0) }
            ) {
                Text(item.title)
                    .font(.system(size: 17, weight: .medium))
                    .strikethrough(item.isFinished)
                    .foregroundStyle(item.isFinished ? .secondary : Theme.ink)
            }

            if !item.parts.isEmpty {
                Text("\(item.donePartCount)/\(item.parts.count)")
                    .font(.system(size: 12, design: .rounded).monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            if !item.isFinished {
                Button {
                    isAddingPart = true
                    isPartFieldFocused = true
                } label: {
                    Image(systemName: "plus.circle")
                        .foregroundStyle(isAddingPart ? Theme.accent : .secondary)
                }
                .buttonStyle(.plain)
                .help("Add a part — episode, chapter, pages, whatever")
            }

            Button {
                store.delete(item)
            } label: {
                Image(systemName: "trash")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .opacity(isHovering ? 1 : 0)
            .help("Delete")
        }
    }

    private var tagLine: some View {
        HStack(spacing: 4) {
            EditableText(
                isEditing: $isEditingTags,
                text: item.tags.joined(separator: ", "),
                font: .system(size: 12),
                allowsEmpty: true,
                completions: store.allTags,
                onCommit: { store.setTags(item, tags: Tag.parse($0)) }
            ) {
                HStack(spacing: 5) {
                    if item.tags.isEmpty {
                        Text("add tags…")
                            .font(.system(size: 12))
                            .foregroundStyle(.tertiary)
                    } else {
                        ForEach(item.tags, id: \.self) { tag in
                            TagChip(tag: tag)
                        }
                    }
                }
            }

            if isHovering && !isEditingTags {
                TagPickerMenu(
                    choices: store.allTags,
                    selected: item.tags,
                    onToggle: { toggleTag($0) },
                    onClear: { store.setTags(item, tags: []) }
                )
            }
        }
        .padding(.leading, 22)
    }

    private func toggleTag(_ tag: String) {
        var tags = item.tags
        if let existing = tags.firstIndex(of: tag) {
            tags.remove(at: existing)
        } else {
            tags.append(tag)
        }
        store.setTags(item, tags: tags)
    }

    @ViewBuilder
    private var partsArea: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(item.pendingParts) { part in
                PartRow(store: store, item: item, part: part)
            }

            if item.donePartCount > 0 {
                Button {
                    showsDoneParts.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: showsDoneParts ? "chevron.down" : "chevron.right")
                            .font(.system(size: 9))
                        Text("\(item.donePartCount) done")
                            .font(.system(size: 12))
                    }
                    .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .padding(.leading, 6)
            }

            if showsDoneParts {
                ForEach(item.parts.filter(\.isDone)) { part in
                    PartRow(store: store, item: item, part: part)
                }
            }

            if isAddingPart {
                addPartField
            }
        }
        .padding(.leading, 22)
    }

    /// Stays open after each Return so a run of episodes goes in without
    /// reaching for the + again; Escape or leaving it empty puts it away.
    private var addPartField: some View {
        TextField("episode 4, chapter 9, pages 40–80…", text: $newPartLabel)
            .textFieldStyle(.plain)
            .font(.system(size: 14))
            .focused($isPartFieldFocused)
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
            .onSubmit {
                store.addPart(to: item, label: newPartLabel)
                newPartLabel = ""
                isPartFieldFocused = true
            }
            .onExitCommand {
                newPartLabel = ""
                isAddingPart = false
            }
            .onChange(of: isPartFieldFocused) { _, focused in
                if !focused && newPartLabel.trimmingCharacters(in: .whitespaces).isEmpty {
                    isAddingPart = false
                }
            }
    }
}

private struct PartRow: View {
    @ObservedObject var store: Store
    let item: Item
    let part: Part

    @State private var isHovering = false
    @State private var isEditingLabel = false

    var body: some View {
        HStack(spacing: 8) {
            Button {
                store.togglePartDone(item: item, part: part)
            } label: {
                Image(systemName: part.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 13))
                    .foregroundStyle(part.isDone ? Theme.accent : .secondary)
            }
            .buttonStyle(.plain)

            EditableText(
                isEditing: $isEditingLabel,
                text: part.label,
                font: .system(size: 14),
                onCommit: { store.renamePart(item: item, part: part, label: $0) }
            ) {
                Text(part.label)
                    .font(.system(size: 14))
                    .strikethrough(part.isDone)
                    .foregroundStyle(part.isDone ? .secondary : .primary)
            }

            Button {
                store.deletePart(item: item, part: part)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .opacity(isHovering ? 1 : 0)
        }
        .contentShape(Rectangle())
        .onHover { isHovering = $0 }
    }
}

/// A tag as it reads in a row — lowercase and quiet, the capsule doing the work
/// a hash mark would otherwise do.
struct TagChip: View {
    let tag: String
    var isActive: Bool = false

    var body: some View {
        Text(tag)
            .font(.system(size: 12))
            .foregroundStyle(isActive ? Theme.paper : Theme.accent)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(
                Capsule().fill(isActive ? Theme.accent : Theme.accentSoft)
            )
    }
}
