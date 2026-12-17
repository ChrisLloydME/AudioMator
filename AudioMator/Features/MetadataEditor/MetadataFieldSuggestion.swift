import Foundation
import TagLibAudioMetadata

struct MetadataFieldSuggestion: Identifiable, Hashable {
    let canonicalKey: String
    let displayName: String
    let purpose: String
    let aliases: [String]
    let searchKeys: [String]

    nonisolated var id: String { canonicalKey }

    nonisolated var detailText: String {
        purpose
    }

    nonisolated static let allSupported: [MetadataFieldSuggestion] = {
        MetadataFieldRegistry.allSchemas
            .filter { !$0.isArtworkField }
            .compactMap(MetadataFieldSuggestion.init(schema:))
            .sorted { lhs, rhs in
                let displayComparison = lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName)
                if displayComparison != .orderedSame {
                    return displayComparison == .orderedAscending
                }

                return lhs.canonicalKey.localizedCaseInsensitiveCompare(rhs.canonicalKey) == .orderedAscending
            }
    }()

    nonisolated init?(schema: MetadataFieldSchema) {
        guard let preferredKey = schema.propertyMapKeys.first else { return nil }

        let canonicalKey = MetadataFieldRegistry.normalizePropertyMapKey(preferredKey)
        guard !canonicalKey.isEmpty else { return nil }

        let aliases = Self.uniqueNormalizedKeys(schema.propertyMapKeys)
        let searchKeys = Self.uniqueSearchKeys([
            MetadataFieldGuide.displayName(for: schema.key),
            MetadataFieldGuide.entries.first { $0.key == schema.key }?.purpose ?? "",
            schema.category.displayName,
            canonicalKey
        ] + aliases)

        self.canonicalKey = canonicalKey
        self.displayName = MetadataFieldGuide.displayName(for: schema.key)
        self.purpose = MetadataFieldGuide.entries.first { $0.key == schema.key }?.purpose ?? ""
        self.aliases = aliases
        self.searchKeys = searchKeys
    }

    nonisolated func matches(query: String) -> Bool {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedQuery.isEmpty else { return true }

        return searchKeys.contains { searchKey in
            searchKey.localizedCaseInsensitiveContains(normalizedQuery)
        }
    }

    nonisolated static func resolvedKey(for input: String, suggestions: [MetadataFieldSuggestion] = allSupported) -> String {
        if input.hasPrefix("\0") {
            return input
        }

        let trimmedInput = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedInput.isEmpty else { return "" }

        if trimmedInput.hasPrefix("\0") {
            return trimmedInput
        }

        let normalizedInput = MetadataFieldRegistry.normalizePropertyMapKey(trimmedInput)
        // Uppercase raw input is explicit; do not redirect DATE to YEAR or
        // retire an existing alias merely because its display name changed.
        if trimmedInput == normalizedInput,
           suggestions.contains(where: { $0.aliases.contains(normalizedInput) }) {
            return normalizedInput
        }

        let displayNameMatches = suggestions.filter {
            $0.displayName.compare(trimmedInput, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }
        if displayNameMatches.count == 1, let match = displayNameMatches.first {
            return match.canonicalKey
        }

        if suggestions.contains(where: { $0.aliases.contains(normalizedInput) }) {
            return normalizedInput
        }
        return normalizedInput.isEmpty ? trimmedInput : normalizedInput
    }

    nonisolated private static func uniqueNormalizedKeys(_ keys: [String]) -> [String] {
        var seenKeys = Set<String>()
        var uniqueKeys: [String] = []

        for key in keys {
            let normalizedKey = MetadataFieldRegistry.normalizePropertyMapKey(key)
            guard !normalizedKey.isEmpty, seenKeys.insert(normalizedKey).inserted else { continue }
            uniqueKeys.append(normalizedKey)
        }

        return uniqueKeys
    }

    nonisolated private static func uniqueSearchKeys(_ keys: [String]) -> [String] {
        var seenKeys = Set<String>()
        var uniqueKeys: [String] = []

        for key in keys {
            let searchKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !searchKey.isEmpty else { continue }

            let foldedKey = searchKey.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            guard seenKeys.insert(foldedKey).inserted else { continue }
            uniqueKeys.append(searchKey)
        }

        return uniqueKeys
    }
}

extension MetadataFieldCategory {
    nonisolated var displayName: String {
        switch self {
        case .basic:
            return L10n.string("Basic")
        case .numbering:
            return L10n.string("Numbering")
        case .artwork:
            return L10n.string("Artwork")
        case .lyricsAndComments:
            return L10n.string("Lyrics & Comments")
        case .dates:
            return L10n.string("Dates")
        case .people:
            return L10n.string("People")
        case .peopleRoles:
            return L10n.string("People Roles")
        case .sorting:
            return L10n.string("Sorting")
        case .identifiers:
            return L10n.string("Identifiers")
        case .release:
            return L10n.string("Release")
        case .replayGain:
            return L10n.string("ReplayGain")
        case .itunes:
            return "iTunes"
        case .technical:
            return L10n.string("Technical")
        case .custom:
            return L10n.string("Custom")
        }
    }
}
