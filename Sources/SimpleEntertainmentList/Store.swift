import Foundation

@MainActor
final class Store: ObservableObject {
    @Published var items: [Item] = [] {
        didSet { save() }
    }

    /// Tags outlive the items wearing them — finish the last show on the list and
    /// "show" is still there to pick next time. Seeded with the everyday five.
    @Published private(set) var savedTags: [String] = Store.starterTags {
        didSet { saveTags() }
    }

    static let starterTags = ["audiobook", "ebook", "sports", "show", "movie"]

    private let fileURL: URL
    private let tagsURL: URL

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SimpleEntertainmentList", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("items.json")
        tagsURL = dir.appendingPathComponent("tags.json")
        load()
        loadTags()
    }

    /// Tags in use come first, most-used first, so the filter bar leads with the
    /// ones that earn their space; saved-but-unused tags trail in the order they
    /// were saved, still one click away.
    var allTags: [String] {
        var counts: [String: Int] = [:]
        for item in items {
            for tag in item.tags { counts[tag, default: 0] += 1 }
        }
        let used = counts.keys.sorted { lhs, rhs in
            counts[lhs] == counts[rhs] ? lhs < rhs : counts[lhs]! > counts[rhs]!
        }
        return used + savedTags.filter { counts[$0] == nil }
    }

    /// A tag with nothing wearing it is the only kind worth forgetting — the rest
    /// would just reappear from the items themselves.
    func isUnused(_ tag: String) -> Bool {
        !items.contains { $0.hasTag(tag) }
    }

    func remember(_ tags: [String]) {
        let fresh = tags.filter { !savedTags.contains($0) }
        guard !fresh.isEmpty else { return }
        savedTags.append(contentsOf: fresh)
    }

    func forget(_ tag: String) {
        savedTags.removeAll { $0 == tag }
    }

    func add(title: String, tags: [String]) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        items.insert(Item(title: trimmed, tags: tags), at: 0)
        remember(tags)
    }

    /// Retitle in place — handy when the same thing comes round again with new
    /// details, like a team playing back-to-back nights at different times.
    func rename(_ item: Item, title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = index(of: item) else { return }
        items[index].title = trimmed
    }

    func setTags(_ item: Item, tags: [String]) {
        guard let index = index(of: item) else { return }
        items[index].tags = tags
        remember(tags)
    }

    func toggleFinished(_ item: Item) {
        guard let index = index(of: item) else { return }
        items[index].isFinished.toggle()
    }

    func delete(_ item: Item) {
        items.removeAll { $0.id == item.id }
    }

    func addPart(to item: Item, label: String) {
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = index(of: item) else { return }
        items[index].parts.append(Part(label: trimmed))
    }

    func renamePart(item: Item, part: Part, label: String) {
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let itemIndex = index(of: item),
              let partIndex = index(of: part, in: itemIndex) else { return }
        items[itemIndex].parts[partIndex].label = trimmed
    }

    func togglePartDone(item: Item, part: Part) {
        guard let itemIndex = index(of: item),
              let partIndex = index(of: part, in: itemIndex) else { return }
        items[itemIndex].parts[partIndex].isDone.toggle()
    }

    func deletePart(item: Item, part: Part) {
        guard let itemIndex = index(of: item) else { return }
        items[itemIndex].parts.removeAll { $0.id == part.id }
    }

    private func index(of item: Item) -> Int? {
        items.firstIndex { $0.id == item.id }
    }

    private func index(of part: Part, in itemIndex: Int) -> Int? {
        items[itemIndex].parts.firstIndex { $0.id == part.id }
    }

    /// A file we can't read is a file we leave alone — decoding into an empty
    /// list would immediately save that emptiness back over the real data.
    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([Item].self, from: data) else { return }
        items = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: fileURL)
    }

    /// No tags file yet means a first run on this version: keep the starters and
    /// fold in whatever the existing items are already tagged with.
    private func loadTags() {
        guard let data = try? Data(contentsOf: tagsURL),
              let decoded = try? JSONDecoder().decode([String].self, from: data) else {
            remember(items.flatMap(\.tags))
            saveTags()  // Write the starters out now, so forgetting one sticks.
            return
        }
        savedTags = decoded
        remember(items.flatMap(\.tags))
    }

    private func saveTags() {
        guard let data = try? JSONEncoder().encode(savedTags) else { return }
        try? data.write(to: tagsURL)
    }
}
