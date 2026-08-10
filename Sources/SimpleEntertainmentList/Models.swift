import Foundation

/// Tags are freeform — "sports", "audiobook", "with dad", whatever. They're kept
/// lowercase so the same tag typed two ways stays one tag.
enum Tag {
    static func normalize(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Splits a typed list like "sports, playoffs" into distinct tags, order kept.
    static func parse(_ raw: String) -> [String] {
        var seen: Set<String> = []
        return raw.split(whereSeparator: { $0 == "," || $0 == "\n" })
            .compactMap { normalize(String($0)) }
            .filter { seen.insert($0).inserted }
    }
}

/// A piece of an item — an episode number, a chapter, "pages 40-80". Optional:
/// an item is perfectly fine as just a title.
struct Part: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var label: String
    var isDone: Bool = false

    enum CodingKeys: String, CodingKey {
        case id, label, isDone
        case legacyWatched = "watched"
    }

    init(label: String) {
        self.label = label
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        label = try c.decode(String.self, forKey: .label)
        let legacyWatched = try c.decodeIfPresent(Bool.self, forKey: .legacyWatched) ?? false
        isDone = try c.decodeIfPresent(Bool.self, forKey: .isDone) ?? legacyWatched
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(label, forKey: .label)
        try c.encode(isDone, forKey: .isDone)
    }
}

struct Item: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var title: String
    var tags: [String] = []
    var isFinished: Bool = false
    var parts: [Part] = []
    var dateAdded: Date = Date()

    enum CodingKeys: String, CodingKey {
        case id, title, tags, isFinished, parts, dateAdded
        case legacyKind = "kind"
        case legacyEpisodes = "episodes"
        case legacyIsDone = "isDone"
    }

    init(title: String, tags: [String] = []) {
        self.title = title
        self.tags = tags
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decode(String.self, forKey: .title)
        dateAdded = try c.decodeIfPresent(Date.self, forKey: .dateAdded) ?? Date()

        // Categories used to be a fixed enum; they're just another tag now.
        let legacyKind = try c.decodeIfPresent(String.self, forKey: .legacyKind)
        tags = try c.decodeIfPresent([String].self, forKey: .tags)
            ?? legacyKind.flatMap { Tag.normalize($0).map { [$0] } }
            ?? []

        let legacyDone = try c.decodeIfPresent(Bool.self, forKey: .legacyIsDone) ?? false
        isFinished = try c.decodeIfPresent(Bool.self, forKey: .isFinished) ?? legacyDone
        parts = try c.decodeIfPresent([Part].self, forKey: .parts)
            ?? c.decodeIfPresent([Part].self, forKey: .legacyEpisodes)
            ?? []
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(title, forKey: .title)
        try c.encode(tags, forKey: .tags)
        try c.encode(isFinished, forKey: .isFinished)
        try c.encode(parts, forKey: .parts)
        try c.encode(dateAdded, forKey: .dateAdded)
    }

    var pendingParts: [Part] { parts.filter { !$0.isDone } }
    var donePartCount: Int { parts.count - pendingParts.count }

    func hasTag(_ tag: String) -> Bool {
        tags.contains(tag)
    }
}
