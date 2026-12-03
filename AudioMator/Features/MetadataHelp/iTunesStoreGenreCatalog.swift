import Foundation

nonisolated struct iTunesStoreGenreCatalog: Sendable {
    struct Row: Identifiable, Equatable, Sendable {
        let id: Int
        let name: String
        let category: String
        let mediaID: Int
    }

    struct MediaCategory: Hashable, Identifiable, Sendable {
        let id: Int
        let name: String
    }

    static let musicID = 34
    static let builtIn = makeBuiltIn()

    let snapshotDate: String
    let rows: [Row]

    var mediaCategories: [Row] {
        rows.filter { $0.id == $0.mediaID }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func rowCount(mediaID: Int?) -> Int {
        guard let mediaID else { return rows.count }
        return rows.reduce(into: 0) { count, row in
            if row.mediaID == mediaID { count += 1 }
        }
    }

    static func parseTable(_ table: String, mediaID: Int) -> [Row] {
        var parsed: [Row] = []
        table.enumerateLines { line, _ in
            guard !line.isEmpty else { return }
            let parts = line.split(separator: "\t", maxSplits: 2, omittingEmptySubsequences: false)
            guard parts.count >= 2, let id = Int(parts[0]) else { return }
            let category = parts.count == 3 ? String(parts[2]) : ""
            parsed.append(
                Row(
                    id: id,
                    name: String(parts[1]),
                    category: category,
                    mediaID: mediaID
                )
            )
        }
        return parsed
    }

    func matching(_ query: String, mediaID: Int?) -> [Row] {
        let value = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let numericID = Int(value)
        let words = value.split(whereSeparator: \.isWhitespace).map(String.init)

        return rows.filter { row in
            guard mediaID == nil || row.mediaID == mediaID else { return false }
            if let numericID { return row.id == numericID }
            return words.allSatisfy { word in
                row.name.localizedStandardContains(word) || row.category.localizedStandardContains(word)
            }
        }
    }
}
