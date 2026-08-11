import Foundation

@MainActor
final class Store: ObservableObject {
    @Published var items: [Item] = [] {
        didSet { save() }
    }

    private let fileURL: URL

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SimpleEntertainmentList", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("items.json")
        load()
    }

    /// Every tag in use, most-used first, so the filter bar leads with the ones
    /// that actually earn their space.
    var allTags: [String] {
        var counts: [String: Int] = [:]
        for item in items {
            for tag in item.tags { counts[tag, default: 0] += 1 }
        }
        return counts.keys.sorted { lhs, rhs in
            counts[lhs] == counts[rhs] ? lhs < rhs : counts[lhs]! > counts[rhs]!
        }
    }

    func add(title: String, tags: [String]) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        items.insert(Item(title: trimmed, tags: tags), at: 0)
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
}
