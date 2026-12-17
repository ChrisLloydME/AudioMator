import Foundation

nonisolated enum iTunesProviderSearchMode: String, Sendable {
    case track
    case album
    case file
    case link
    case upc
}

nonisolated struct iTunesProviderFileInput: Equatable, Hashable, Sendable {
    let id: String
    let displayTitle: String
    let title: String
    let artist: String
    let albumArtist: String
    let album: String
    let trackNumber: String
    let discNumber: String
    let trackTotal: Int
    let durationMilliseconds: Int?
    let releaseDate: String
    let barcode: String
    let albumID: String

    var preferredDisplayTitle: String {
        if !title.isEmpty { return title }
        if !displayTitle.isEmpty { return displayTitle }
        return "Selected File"
    }

    var normalizedTrackNumber: Int? {
        OnlineMetadataSelectionCore.normalizedPositiveIndex(trackNumber)
    }

    var normalizedDiscNumber: Int? {
        OnlineMetadataSelectionCore.normalizedPositiveIndex(discNumber)
    }

    var normalizedReleaseYear: String {
        OnlineMetadataSelectionCore.normalizedReleaseYear(releaseDate)
    }

    var artistCandidates: [String] {
        OnlineMetadataSelectionCore.deduplicatedTrimmedValues([artist, albumArtist])
    }
}

nonisolated enum iTunesProviderURLBuilder {
    static func normalizedCountry(_ country: String) throws -> String {
        let normalized = country.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard normalized.count == 2 else { throw CoreProviderRequestError.invalidCountry }
        return normalized
    }

    static func searchQueryItems(
        term: String,
        country: String,
        entity: String,
        limit: Int
    ) throws -> [URLQueryItem] {
        [
            URLQueryItem(name: "term", value: term),
            URLQueryItem(name: "country", value: try normalizedCountry(country)),
            URLQueryItem(name: "media", value: "music"),
            URLQueryItem(name: "entity", value: entity),
            URLQueryItem(name: "limit", value: String(min(max(limit, 1), 200)))
        ]
    }

    static func lookupQueryItems(
        idName: String,
        idValue: String,
        country: String,
        includeSongs: Bool
    ) throws -> [URLQueryItem] {
        var queryItems = [
            URLQueryItem(name: idName, value: idValue),
            URLQueryItem(name: "country", value: try normalizedCountry(country))
        ]
        if includeSongs {
            queryItems.append(URLQueryItem(name: "entity", value: "song"))
            queryItems.append(URLQueryItem(name: "limit", value: "200"))
        }
        return queryItems
    }

    static func url(
        path: String,
        queryItems: [URLQueryItem],
        languageQueryItem: URLQueryItem? = nil
    ) throws -> URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "itunes.apple.com"
        components.path = path
        components.queryItems = queryItems
        if let languageQueryItem {
            components.queryItems?.append(languageQueryItem)
        }
        guard let url = components.url else { throw CoreProviderRequestError.failedToBuildURL }
        return url
    }
}

nonisolated struct iTunesProviderSearchQuery: Equatable, Sendable {
    var mode: iTunesProviderSearchMode = .track
    var title: String = ""
    var artist: String = ""
    var album: String = ""
    var upc: String = ""
    var link: String = ""
    var country: String = "us"
    var fileInputs: [iTunesProviderFileInput] = []

    var isEmpty: Bool {
        switch mode {
        case .track:
            return title.trimmediTunesCore.isEmpty && artist.trimmediTunesCore.isEmpty && album.trimmediTunesCore.isEmpty
        case .album:
            return album.trimmediTunesCore.isEmpty && artist.trimmediTunesCore.isEmpty
        case .file:
            return fileInputs.isEmpty
        case .link:
            return link.trimmediTunesCore.isEmpty
        case .upc:
            return upc.trimmediTunesCore.isEmpty
        }
    }

    var selectionSummary: OnlineMetadataFileSelectionSummary? {
        guard !fileInputs.isEmpty else { return nil }
        return OnlineMetadataSelectionCore.summary(
            albums: fileInputs.map(\.album),
            albumArtists: fileInputs.map { $0.albumArtist.isEmpty ? $0.artist : $0.albumArtist },
            primaryArtists: fileInputs.map(\.artist),
            trackTotals: fileInputs.map(\.trackTotal),
            releaseDates: fileInputs.map(\.releaseDate),
            barcodes: fileInputs.map(\.barcode),
            providerAlbumIDs: fileInputs.map(\.albumID)
        )
    }

    var searchTerm: String {
        switch mode {
        case .track:
            return [title, artist, album].map(\.trimmediTunesCore).filter { !$0.isEmpty }.joined(separator: " ")
        case .album:
            return [album, artist].map(\.trimmediTunesCore).filter { !$0.isEmpty }.joined(separator: " ")
        case .file:
            guard let summary = selectionSummary else { return "" }
            if summary.isMultiFile {
                return [summary.albumCandidate, summary.albumArtistCandidate].filter { !$0.isEmpty }.joined(separator: " ")
            }
            guard let file = fileInputs.first else { return "" }
            return [file.title, file.artist, file.album].filter { !$0.isEmpty }.joined(separator: " ")
        case .link:
            return link
        case .upc:
            return upc
        }
    }

    func searchURL(
        entity: String,
        limit: Int,
        languageQueryItem: URLQueryItem? = nil
    ) throws -> URL {
        let items = try iTunesProviderURLBuilder.searchQueryItems(
            term: searchTerm,
            country: country,
            entity: entity,
            limit: limit
        )
        return try iTunesProviderURLBuilder.url(
            path: "/search",
            queryItems: items,
            languageQueryItem: languageQueryItem
        )
    }

    func lookupURL(
        idName: String,
        idValue: String,
        country: String,
        includeSongs: Bool,
        languageQueryItem: URLQueryItem? = nil
    ) throws -> URL {
        let items = try iTunesProviderURLBuilder.lookupQueryItems(
            idName: idName,
            idValue: idValue,
            country: country,
            includeSongs: includeSongs
        )
        return try iTunesProviderURLBuilder.url(
            path: "/lookup",
            queryItems: items,
            languageQueryItem: languageQueryItem
        )
    }
}

nonisolated enum iTunesProviderLinkTarget: Equatable, Sendable {
    case album(Int)
    case track(Int)
}

nonisolated enum iTunesProviderLinkParser {
    static func parse(_ rawValue: String) throws -> iTunesProviderLinkTarget {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CoreProviderRequestError.invalidLink }
        if let id = Int(trimmed) {
            return .album(id)
        }

        let normalized = trimmed.contains("://") ? trimmed : "https://\(trimmed)"
        guard let components = URLComponents(string: normalized) else {
            throw CoreProviderRequestError.invalidLink
        }

        let pathParts = components.path.split(separator: "/").map(String.init)
        let resourceType = pathParts.first?.count == 2 ? pathParts.dropFirst().first : pathParts.first
        let isSongPath = resourceType?.caseInsensitiveCompare("song") == .orderedSame

        let queryItems = components.queryItems ?? []
        if let trackID = queryItems.first(where: { $0.name == "i" })?.value.flatMap(Int.init) {
            return .track(trackID)
        }

        if let idValue = queryItems.first(where: { $0.name == "id" })?.value.flatMap(Int.init) {
            return isSongPath ? .track(idValue) : .album(idValue)
        }

        if let idPart = pathParts.last(where: { $0.lowercased().hasPrefix("id") }) {
            let digits = String(idPart.dropFirst(2))
            if let id = Int(digits) {
                return isSongPath ? .track(id) : .album(id)
            }
        }

        // Apple Music share links put a bare numeric ID in the last path component
        // (for example /us/album/name/1440833098 or /us/song/1544494392).
        if let lastPart = pathParts.last, let id = Int(lastPart) {
            return isSongPath ? .track(id) : .album(id)
        }

        throw CoreProviderRequestError.unsupportedLink
    }
}

nonisolated enum CoreProviderRequestError: Error, Equatable, Sendable {
    case invalidCountry
    case invalidLink
    case unsupportedLink
    case failedToBuildURL
}

private extension String {
    nonisolated var trimmediTunesCore: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
