import SwiftUI

enum SortOrder: String, CaseIterable, Identifiable {
    case newest = "Newest first"
    case oldest = "Oldest first"
    case title = "Title A–Z"
    case remaining = "Most left to do"

    var id: String { rawValue }
}

struct ContentView: View {
    @EnvironmentObject var store: Store
    @State private var newTitle: String = ""
    @State private var newTags: String = ""
    @State private var activeTag: String? = nil
    @State private var sortOrder: SortOrder = .newest
    @State private var groupsByTag = false

    /// Items with no tag at all still need somewhere to live when grouping.
    private static let untaggedGroup = "no tag"

    private var visibleItems: [Item] {
        guard let activeTag else { return store.items }
        return store.items.filter { $0.hasTag(activeTag) }
    }

    private var openItems: [Item] { sorted(visibleItems.filter { !$0.isFinished }) }
    private var finishedItems: [Item] { sorted(visibleItems.filter(\.isFinished)) }

    private func sorted(_ items: [Item]) -> [Item] {
        switch sortOrder {
        case .newest: return items.sorted { $0.dateAdded > $1.dateAdded }
        case .oldest: return items.sorted { $0.dateAdded < $1.dateAdded }
        case .title: return items.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        case .remaining: return items.sorted { $0.pendingParts.count > $1.pendingParts.count }
        }
    }

    /// Open items split into a section per tag, in the same order the filter bar
    /// uses. An item wearing two tags shows up under both — that's the point of
    /// tags over categories.
    private var groupedOpenItems: [(tag: String, items: [Item])] {
        let open = openItems
        var groups: [(String, [Item])] = store.allTags.compactMap { tag in
            let matches = open.filter { $0.hasTag(tag) }
            return matches.isEmpty ? nil : (tag, matches)
        }
        let untagged = open.filter { $0.tags.isEmpty }
        if !untagged.isEmpty {
            groups.append((Self.untaggedGroup, untagged))
        }
        return groups
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            addBar
            controlBar
            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if groupsByTag {
                        ForEach(groupedOpenItems, id: \.tag) { group in
                            sectionHeader(group.tag)
                            rows(group.items)
                        }
                    } else {
                        rows(openItems)
                    }

                    if !finishedItems.isEmpty {
                        sectionHeader("Finished")
                        rows(finishedItems)
                    }

                    if visibleItems.isEmpty {
                        Text(emptyMessage)
                            .font(.system(size: 15))
                            .foregroundStyle(.secondary)
                            .padding(18)
                    }
                }
            }
            .background(Theme.paper)
        }
        .frame(minWidth: 480, minHeight: 560)
        .background(Theme.paper)
    }

    private func rows(_ items: [Item]) -> some View {
        ForEach(items) { item in
            ItemRowView(store: store, item: item)
            Divider().padding(.leading, 18)
        }
    }

    private var emptyMessage: String {
        if let activeTag {
            return "Nothing tagged \(activeTag) right now."
        }
        return "Nothing on the list yet — add a title above, then tag it however you like."
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.secondary)
            .tracking(0.6)
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 6)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text("Simple Entertainment List")
                .font(Theme.displayFont)
                .foregroundStyle(Theme.ink)
            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .padding(.bottom, 4)
    }

    private var addBar: some View {
        HStack(spacing: 8) {
            TextField("Add a title…", text: $newTitle)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 15))
                .onSubmit(addItem)

            HStack(spacing: 2) {
                TextField(tagFieldPrompt, text: $newTags)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .tagCompletion(text: $newTags, choices: store.allTags, font: .system(size: 13))
                    .onSubmit(addItem)

                TagPickerMenu(
                    choices: store.allTags,
                    selected: Tag.parse(newTags),
                    onToggle: { toggleNewTag($0) },
                    onClear: { newTags = "" }
                )
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(Theme.accentSoft.opacity(0.5))
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .strokeBorder(.separator, lineWidth: 1)
                    )
            )
            .frame(width: 150)
            .help("Pick from tags you already use, or type new ones separated by commas")

            Button("Add", action: addItem)
                .disabled(newTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                .tint(Theme.accent)
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 8)
    }

    /// With a tag filtered, the tag you'd type is already on screen — new items
    /// just join the filter unless you say otherwise.
    private var tagFieldPrompt: String {
        activeTag ?? "tags"
    }

    private func toggleNewTag(_ tag: String) {
        var tags = Tag.parse(newTags)
        if let existing = tags.firstIndex(of: tag) {
            tags.remove(at: existing)
        } else {
            tags.append(tag)
        }
        newTags = tags.joined(separator: ", ")
    }

    /// Tags double as the filter; sorting and grouping sit beside them so the
    /// three ways of arranging the list live in one strip.
    private var controlBar: some View {
        HStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(store.allTags, id: \.self) { tag in
                        Button {
                            activeTag = (activeTag == tag) ? nil : tag
                        } label: {
                            TagChip(tag: tag, isActive: activeTag == tag)
                        }
                        .buttonStyle(.plain)
                        .help(activeTag == tag ? "Show everything again" : "Show only \(tag)")
                        .contextMenu {
                            // Only offered for tags nothing is wearing — a tag
                            // still in use would just come straight back.
                            if store.isUnused(tag) {
                                Button("Forget “\(tag)”") {
                                    if activeTag == tag { activeTag = nil }
                                    store.forget(tag)
                                }
                            }
                        }
                    }
                }
            }

            Spacer(minLength: 0)

            arrangeMenu
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
    }

    private var arrangeMenu: some View {
        Menu {
            Picker("Sort", selection: $sortOrder) {
                ForEach(SortOrder.allCases) { order in
                    Text(order.rawValue).tag(order)
                }
            }
            .pickerStyle(.inline)

            Divider()

            Toggle("Group by tag", isOn: $groupsByTag)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "arrow.up.arrow.down")
                    .font(.system(size: 11))
                Text(groupsByTag ? "Grouped" : "Sort")
                    .font(.system(size: 12))
            }
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .tint(Theme.accent)
    }

    private func addItem() {
        // A ghost tag on screen is the tag you meant — Return takes it with you.
        newTags = TagCompletion.accepting(newTags, in: store.allTags)
        var tags = Tag.parse(newTags)
        if tags.isEmpty, let activeTag {
            tags = [activeTag]
        }
        store.add(title: newTitle, tags: tags)
        newTitle = ""
        // Tags stay put on purpose — adding three ball games in a row shouldn't
        // mean typing "sports" three times. Clear them from the field or the menu.
    }
}
