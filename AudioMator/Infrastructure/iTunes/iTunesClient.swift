import Foundation

nonisolated enum iTunesSearchMode: String, CaseIterable, Identifiable, Sendable {
    case track
    case album
    case file
    case link
    case upc

    var id: String { rawValue }

    nonisolated var displayName: String {
        switch self {
        case .track: return "Track"
        case .album: return "Album"
        case .file: return "File"
        case .link: return "Link"
        case .upc: return "UPC"
        }
    }
}

nonisolated enum iTunesStorefront: String, CaseIterable, Identifiable, Hashable, Sendable {
    case us
    case cn
    case hk
    case tw
    case jp
    case kr
    case gb
    case de
    case fr
    case ca
    case au

    var id: String { rawValue }
    var countryCode: String { rawValue }

    var emoji: String {
        switch self {
        case .us: return "🇺🇸"
        case .cn: return "🇨🇳"
        case .hk: return "🇭🇰"
        case .tw: return "🇹🇼"
        case .jp: return "🇯🇵"
        case .kr: return "🇰🇷"
        case .gb: return "🇬🇧"
        case .de: return "🇩🇪"
        case .fr: return "🇫🇷"
        case .ca: return "🇨🇦"
        case .au: return "🇦🇺"
        }
    }

    var displayName: String {
        switch self {
        case .us: return "United States"
        case .cn: return "China Mainland"
        case .hk: return "Hong Kong"
        case .tw: return "Taiwan"
        case .jp: return "Japan"
        case .kr: return "South Korea"
        case .gb: return "United Kingdom"
        case .de: return "Germany"
        case .fr: return "France"
        case .ca: return "Canada"
        case .au: return "Australia"
        }
    }

    var menuTitle: String {
        "\(emoji) \(displayName)"
    }

    var catalogLanguages: (defaultLanguage: iTunesCatalogLanguage, alternatives: [iTunesCatalogLanguage]) {
        switch self {
        case .us:
            return (.english, [
                .spanishMexico, .arabic, .russian, .simplifiedChinese, .traditionalChineseTaiwan,
                .french, .korean, .portugueseBrazil, .vietnamese
            ])
        case .cn: return (.simplifiedChinese, [.english])
        case .hk: return (.traditionalChineseHongKong, [.english, .traditionalChineseTaiwan])
        case .tw: return (.traditionalChineseTaiwan, [.english])
        case .jp: return (.japanese, [.english])
        case .kr: return (.korean, [.english])
        case .gb: return (.englishUK, [])
        case .de: return (.german, [.english])
        case .fr: return (.french, [.english])
        case .ca: return (.englishCanada, [.frenchCanada])
        case .au: return (.englishAustralia, [.englishUK])
        }
    }
}

nonisolated enum iTunesCatalogLanguage: String, Sendable {
    case english = "en_us"
    case englishUK = "en-GB"
    case englishCanada = "en_ca"
    case englishAustralia = "en_au"
    case simplifiedChinese = "zh_cn"
    case traditionalChineseHongKong = "zh_hk"
    case traditionalChineseTaiwan = "zh_tw"
    case japanese = "ja_jp"
    case korean = "ko_kr"
    case german = "de_de"
    case french = "fr_fr"
    case frenchCanada = "fr_ca"
    case spanishMexico = "es-MX"
    case arabic = "ar"
    case russian = "ru"
    case portugueseBrazil = "pt_br"
    case vietnamese = "vi_vn"

    var displayName: String {
        switch self {
        case .english: return String(localized: "English")
        case .englishUK: return String(localized: "English (UK)")
        case .englishCanada: return String(localized: "English (Canada)")
        case .englishAustralia: return String(localized: "English (Australia)")
        case .simplifiedChinese: return String(localized: "Simplified Chinese")
        case .traditionalChineseHongKong: return String(localized: "Traditional Chinese (Hong Kong)")
        case .traditionalChineseTaiwan: return String(localized: "Traditional Chinese (Taiwan)")
        case .japanese: return String(localized: "Japanese")
        case .korean: return String(localized: "Korean")
        case .german: return String(localized: "German")
        case .french: return String(localized: "French")
        case .frenchCanada: return String(localized: "French (Canada)")
        case .spanishMexico: return String(localized: "Spanish (Mexico)")
        case .arabic: return String(localized: "Arabic")
        case .russian: return String(localized: "Russian")
        case .portugueseBrazil: return String(localized: "Portuguese (Brazil)")
        case .vietnamese: return String(localized: "Vietnamese")
        }
    }

    var queryItem: URLQueryItem {
        switch self {
        case .englishUK, .spanishMexico, .arabic, .russian:
            return URLQueryItem(name: "l", value: rawValue)
        default:
            return URLQueryItem(name: "lang", value: rawValue)
        }
    }
}

nonisolated struct iTunesFileSearchInput: Identifiable, Equatable, Hashable, Sendable {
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
    let itunesAlbumID: String
    let itunesArtistID: String
    let itunesCatalogID: String

    nonisolated var preferredDisplayTitle: String {
        if !title.isEmpty { return title }
        if !displayTitle.isEmpty { return displayTitle }
        return "Selected File"
    }

    nonisolated var normalizedTrackNumber: Int? {
        OnlineMetadataSelectionCore.normalizedPositiveIndex(trackNumber)
    }

    nonisolated var normalizedDiscNumber: Int? {
        OnlineMetadataSelectionCore.normalizedPositiveIndex(discNumber)
    }

    nonisolated var normalizedReleaseYear: String {
        OnlineMetadataSelectionCore.normalizedReleaseYear(releaseDate)
    }

    nonisolated var artistCandidates: [String] {
        let values = [artist, albumArtist]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return (Array(NSOrderedSet(array: values)) as? [String]) ?? values
    }
}

nonisolated struct iTunesFileSelectionSummary: Equatable, Hashable, Sendable {
    let files: [iTunesFileSearchInput]
    let albumCandidate: String
    let albumArtistCandidate: String
    let primaryArtistCandidate: String
    let totalSelectedFiles: Int
    let trackCountCandidate: Int
    let releaseYearCandidate: String
    let barcodeCandidate: String
    let itunesAlbumIDCandidate: String
    let distinctAlbumCount: Int
    let distinctArtistCount: Int

    init(files: [iTunesFileSearchInput]) {
        self.files = files
        let summary = OnlineMetadataSelectionCore.summary(
            albums: files.map(\.album),
            albumArtists: files.map { $0.albumArtist.isEmpty ? $0.artist : $0.albumArtist },
            primaryArtists: files.map(\.artist),
            trackTotals: files.map(\.trackTotal),
            releaseDates: files.map(\.releaseDate),
            barcodes: files.map(\.barcode),
            providerAlbumIDs: files.map(\.itunesAlbumID)
        )
        self.totalSelectedFiles = summary.totalSelectedFiles
        self.albumCandidate = summary.albumCandidate
        self.albumArtistCandidate = summary.albumArtistCandidate
        self.primaryArtistCandidate = summary.primaryArtistCandidate
        self.trackCountCandidate = summary.trackCountCandidate
        self.releaseYearCandidate = summary.releaseYearCandidate
        self.barcodeCandidate = summary.barcodeCandidate
        self.itunesAlbumIDCandidate = summary.providerAlbumIDCandidate
        self.distinctAlbumCount = summary.distinctAlbumCount
        self.distinctArtistCount = summary.distinctArtistCount
    }

    nonisolated var isMultiFile: Bool { files.count > 1 }
    nonisolated var selectionLooksMixed: Bool { distinctAlbumCount > 1 || distinctArtistCount > 1 }

}

nonisolated struct iTunesSearchQuery: Equatable, Sendable {
    var mode: iTunesSearchMode = .track
    var title: String = ""
    var artist: String = ""
    var album: String = ""
    var upc: String = ""
    var link: String = ""
    var country: String = "us"
    var language: iTunesCatalogLanguage?
    var fileInputs: [iTunesFileSearchInput] = []

    var isEmpty: Bool {
        switch mode {
        case .track:
            return title.trimmedForiTunes.isEmpty && artist.trimmedForiTunes.isEmpty && album.trimmedForiTunes.isEmpty
        case .album:
            return album.trimmedForiTunes.isEmpty && artist.trimmedForiTunes.isEmpty
        case .file:
            return effectiveFileInputs.isEmpty
        case .link:
            return link.trimmedForiTunes.isEmpty
        case .upc:
            return upc.trimmedForiTunes.isEmpty
        }
    }

    var effectiveFileInputs: [iTunesFileSearchInput] { fileInputs }

    var fileSelectionSummary: iTunesFileSelectionSummary? {
        guard !effectiveFileInputs.isEmpty else { return nil }
        return iTunesFileSelectionSummary(files: effectiveFileInputs)
    }

    var searchTerm: String {
        switch mode {
        case .track:
            return [title, artist, album].map(\.trimmedForiTunes).filter { !$0.isEmpty }.joined(separator: " ")
        case .album:
            return [album, artist].map(\.trimmedForiTunes).filter { !$0.isEmpty }.joined(separator: " ")
        case .file:
            guard let summary = fileSelectionSummary else { return "" }
            if summary.isMultiFile {
                return [summary.albumCandidate, summary.albumArtistCandidate].filter { !$0.isEmpty }.joined(separator: " ")
            }
            guard let file = summary.files.first else { return "" }
            return [file.title, file.artist, file.album].filter { !$0.isEmpty }.joined(separator: " ")
        case .link:
            return link
        case .upc:
            return upc
        }
    }
}

nonisolated enum iTunesSearchResults: Equatable, Sendable {
    case tracks([iTunesTrackResult])
    case albums([iTunesAlbumResult])

    var count: Int {
        switch self {
        case .tracks(let values): return values.count
        case .albums(let values): return values.count
        }
    }

    var isEmpty: Bool { count == 0 }
}

nonisolated struct iTunesTrackResult: Identifiable, Equatable, Hashable, Sendable {
    let trackID: Int
    let collectionID: Int?
    let artistID: Int?
    let collectionArtistID: Int?
    let trackName: String
    let artistName: String
    let collectionArtistName: String
    let collectionName: String
    let trackNumber: Int
    let trackCount: Int
    let discNumber: Int
    let discCount: Int
    let durationMilliseconds: Int?
    let releaseDate: String
    let primaryGenreName: String
    let country: String
    let copyright: String
    let contentAdvisoryRating: String
    let kind: String
    let wrapperType: String
    let trackExplicitness: String
    let collectionExplicitness: String
    let trackViewURL: URL?
    let collectionViewURL: URL?
    let artistViewURL: URL?

    var id: Int { trackID }
    var isExplicit: Bool { contentAdvisory == .explicit }
    var contentAdvisory: ContentAdvisory? {
        ContentAdvisory.fromiTunesExplicitness(trackExplicitness)
    }
}

nonisolated struct iTunesAlbumResult: Identifiable, Equatable, Hashable, Sendable {
    let collectionID: Int
    let artistID: Int?
    let collectionArtistID: Int?
    let collectionName: String
    let artistName: String
    let collectionArtistName: String
    let trackCount: Int
    let releaseDate: String
    let primaryGenreName: String
    let country: String
    let copyright: String
    let contentAdvisoryRating: String
    let collectionExplicitness: String
    let collectionViewURL: URL?
    let artistViewURL: URL?
    var selectionMatchPreview: iTunesAlbumMatchPreview?
    var selectionMatchScore: Double?

    var id: Int { collectionID }
    var isExplicit: Bool { collectionExplicitness == "explicit" }
    var contentAdvisory: ContentAdvisory? {
        ContentAdvisory.fromiTunesExplicitness(collectionExplicitness)
    }
}

nonisolated struct iTunesAlbumDetail: Equatable, Hashable, Sendable {
    let album: iTunesAlbumResult
    let tracks: [iTunesTrackResult]
    var selectionMatchPreview: iTunesAlbumMatchPreview?
}

nonisolated struct iTunesAlbumMatchAssignment: Identifiable, Equatable, Hashable, Sendable {
    let id: String
    let file: iTunesFileSearchInput
    let track: iTunesTrackResult
    let score: Double
    let reason: String
}

nonisolated struct iTunesAlbumMatchPreview: Equatable, Hashable, Sendable {
    let totalSelectedFiles: Int
    let matchedAssignments: [iTunesAlbumMatchAssignment]
    let unmatchedFiles: [iTunesFileSearchInput]
    let unassignedTracks: [iTunesTrackResult]
    let overallScore: Double
}

nonisolated enum iTunesAlbumMatcher {
    nonisolated static func match(selection: iTunesFileSelectionSummary, detail: iTunesAlbumDetail) -> iTunesAlbumMatchPreview {
        let exactAssignments = greedyAssignments(
            from: buildCandidates(
                files: selection.files,
                tracks: detail.tracks,
                album: detail.album,
                exactOnly: true
            )
        )
        let exactFileIDs = Set(exactAssignments.map(\.file.id))
        let exactTrackIDs = Set(exactAssignments.map(\.track.trackID))

        let similarityAssignments = greedyAssignments(
            from: buildCandidates(
                files: selection.files.filter { !exactFileIDs.contains($0.id) },
                tracks: detail.tracks.filter { !exactTrackIDs.contains($0.trackID) },
                album: detail.album,
                exactOnly: false
            )
        )

        let assignments = (exactAssignments + similarityAssignments)
            .sorted {
                ($0.file.normalizedDiscNumber ?? 0, $0.file.normalizedTrackNumber ?? 0, $0.file.preferredDisplayTitle)
                    < ($1.file.normalizedDiscNumber ?? 0, $1.file.normalizedTrackNumber ?? 0, $1.file.preferredDisplayTitle)
            }

        let assignedFileIDs = Set(assignments.map(\.file.id))
        let assignedTrackIDs = Set(assignments.map(\.track.trackID))
        let unmatched = selection.files.filter { !assignedFileIDs.contains($0.id) }
        let unassignedTracks = detail.tracks.filter { !assignedTrackIDs.contains($0.trackID) }

        let averageTrackScore = assignments.isEmpty
            ? 0
            : assignments.map(\.score).reduce(0, +) / Double(assignments.count)
        let coverage = selection.files.isEmpty ? 0 : Double(assignments.count) / Double(selection.files.count)
        let albumScore = releaseScore(selection: selection, album: detail.album)
        var overallScore = (albumScore * 0.32) + (averageTrackScore * 0.43) + (coverage * 0.25)
        overallScore -= min(0.2, Double(unmatched.count) * 0.035)
        if selection.selectionLooksMixed {
            overallScore -= 0.05
        }

        return iTunesAlbumMatchPreview(
            totalSelectedFiles: selection.files.count,
            matchedAssignments: assignments,
            unmatchedFiles: unmatched,
            unassignedTracks: unassignedTracks,
            overallScore: min(1, max(0, overallScore))
        )
    }

    nonisolated static func rerankTracks(_ tracks: [iTunesTrackResult], file: iTunesFileSearchInput) -> [iTunesTrackResult] {
        tracks.sorted {
            let lhsScore = trackSimilarityScore(track: $0, file: file, album: nil)
            let rhsScore = trackSimilarityScore(track: $1, file: file, album: nil)
            if lhsScore != rhsScore { return lhsScore > rhsScore }
            return trackSort($0, $1)
        }
    }

    private nonisolated static func buildCandidates(
        files: [iTunesFileSearchInput],
        tracks: [iTunesTrackResult],
        album: iTunesAlbumResult?,
        exactOnly: Bool
    ) -> [iTunesAlbumMatchAssignment] {
        var candidates: [iTunesAlbumMatchAssignment] = []

        for file in files {
            for track in tracks {
                guard let candidate = candidateAssignment(file: file, track: track, album: album, exactOnly: exactOnly) else {
                    continue
                }
                candidates.append(candidate)
            }
        }

        return candidates.sorted {
            if $0.score == $1.score {
                return $0.file.preferredDisplayTitle < $1.file.preferredDisplayTitle
            }
            return $0.score > $1.score
        }
    }

    private nonisolated static func greedyAssignments(from candidates: [iTunesAlbumMatchAssignment]) -> [iTunesAlbumMatchAssignment] {
        var assignedFileIDs: Set<String> = []
        var assignedTrackIDs: Set<Int> = []
        var assignments: [iTunesAlbumMatchAssignment] = []

        for candidate in candidates {
            guard !assignedFileIDs.contains(candidate.file.id) else { continue }
            guard !assignedTrackIDs.contains(candidate.track.trackID) else { continue }

            assignedFileIDs.insert(candidate.file.id)
            assignedTrackIDs.insert(candidate.track.trackID)
            assignments.append(candidate)
        }

        return assignments
    }

    private nonisolated static func candidateAssignment(
        file: iTunesFileSearchInput,
        track: iTunesTrackResult,
        album: iTunesAlbumResult?,
        exactOnly: Bool
    ) -> iTunesAlbumMatchAssignment? {
        if let exactReason = exactMatchReason(file: file, track: track) {
            return iTunesAlbumMatchAssignment(
                id: "\(file.id):\(track.trackID)",
                file: file,
                track: track,
                score: exactReason.score,
                reason: exactReason.reason
            )
        }

        guard !exactOnly else { return nil }

        var score = trackSimilarityScore(track: track, file: file, album: album)
        let isTitleVersionMatch = titleVersionMatch(file.title, track.trackName)
        guard score >= 0.48 || (isTitleVersionMatch && score >= 0.38) else { return nil }
        if isTitleVersionMatch {
            score = max(score, 0.62)
        }

        return iTunesAlbumMatchAssignment(
            id: "\(file.id):\(track.trackID)",
            file: file,
            track: track,
            score: score,
            reason: matchReason(file: file, track: track, isTitleVersionMatch: isTitleVersionMatch)
        )
    }

    private nonisolated static func exactMatchReason(file: iTunesFileSearchInput, track: iTunesTrackResult) -> (score: Double, reason: String)? {
        let sameTrackNumber = file.normalizedTrackNumber == track.trackNumber
        let sameDiscNumber = file.normalizedDiscNumber == nil || file.normalizedDiscNumber == track.discNumber
        let titleScore = titleSimilarity(file.title, track.trackName)

        if sameTrackNumber, sameDiscNumber, titleScore >= 0.88 {
            return (0.94, "Track number + title")
        }

        if titleScore >= 0.96,
           durationSimilarity(file.durationMilliseconds, track.durationMilliseconds) >= 0.9,
           bestSimilarity(file.artistCandidates, candidates: [track.artistName, track.collectionArtistName]) >= 0.82 {
            return (0.93, "Title + artist + duration")
        }

        return nil
    }

    private nonisolated static func trackSimilarityScore(
        track: iTunesTrackResult,
        file: iTunesFileSearchInput,
        album: iTunesAlbumResult?
    ) -> Double {
        let albumTitle = album?.collectionName ?? track.collectionName
        let albumArtist = album?.collectionArtistName ?? track.collectionArtistName
        let titleScore = titleSimilarity(file.title, track.trackName)
        let artistScore = bestSimilarity(file.artistCandidates, candidates: [track.artistName, albumArtist])
        let albumScore = FuzzyStringSimilarity.score(file.album, albumTitle)
        let durationScore = durationSimilarity(file.durationMilliseconds, track.durationMilliseconds)
        let trackNumberScore = trackIndexSimilarity(file.normalizedTrackNumber, candidateValue: track.trackNumber)
        let discNumberScore = discIndexSimilarity(file.normalizedDiscNumber, candidateValue: track.discNumber)

        return min(
            1,
            (titleScore * 0.40) +
            (artistScore * 0.17) +
            (durationScore * 0.16) +
            (trackNumberScore * 0.16) +
            (albumScore * 0.07) +
            (discNumberScore * 0.04)
        )
    }

    private nonisolated static func releaseScore(selection: iTunesFileSelectionSummary, album: iTunesAlbumResult) -> Double {
        let albumScore = FuzzyStringSimilarity.score(selection.albumCandidate, album.collectionName) * 0.36
        let artistScore = bestSimilarity(
            [selection.albumArtistCandidate, selection.primaryArtistCandidate].filter { !$0.isEmpty },
            candidates: [album.collectionArtistName, album.artistName]
        ) * 0.26
        let yearScore = yearSimilarity(selection.releaseYearCandidate, candidateDate: album.releaseDate) * 0.10
        let countScore = trackCountSimilarity(selectedCount: selection.trackCountCandidate, albumTrackCount: album.trackCount) * 0.18
        let idScore = Int(selection.itunesAlbumIDCandidate) == album.collectionID ? 0.10 : 0

        return min(1, albumScore + artistScore + yearScore + countScore + idScore)
    }

    private nonisolated static func trackIndexSimilarity(_ expected: Int?, candidateValue: Int) -> Double {
        guard let expected, candidateValue > 0 else { return 0 }
        if expected == candidateValue { return 1 }
        if AudioNumericConversion.boundedDistance(expected, candidateValue, maximum: 1) == 1 { return 0.35 }
        return 0
    }

    private nonisolated static func discIndexSimilarity(_ expected: Int?, candidateValue: Int) -> Double {
        guard let expected, candidateValue > 0 else { return 0 }
        return expected == candidateValue ? 1 : 0
    }

    private nonisolated static func durationSimilarity(_ lhs: Int?, _ rhs: Int?) -> Double {
        guard let lhs, let rhs else { return 0 }
        guard let difference = AudioNumericConversion.boundedDistance(lhs, rhs, maximum: 29_999) else {
            return 0
        }
        return 1 - (Double(difference) / 30_000)
    }

    private nonisolated static func yearSimilarity(_ queryYear: String, candidateDate: String) -> Double {
        let digits = candidateDate.filter(\.isNumber)
        guard digits.count >= 4, !queryYear.isEmpty else { return 0 }
        let candidateYear = String(digits.prefix(4))
        guard let queryValue = Int(queryYear), let candidateValue = Int(candidateYear) else { return 0 }

        guard let difference = AudioNumericConversion.boundedDistance(queryValue, candidateValue, maximum: 2) else {
            return 0
        }

        switch difference {
        case 0: return 1
        case 1: return 0.65
        case 2: return 0.3
        default: return 0
        }
    }

    private nonisolated static func trackCountSimilarity(selectedCount: Int, albumTrackCount: Int) -> Double {
        guard selectedCount > 0, albumTrackCount > 0 else { return 0 }
        if selectedCount == albumTrackCount { return 1 }
        if selectedCount < albumTrackCount { return 0.3 }
        return 0
    }

    private nonisolated static func bestSimilarity(_ queries: [String], candidates: [String]) -> Double {
        var best = 0.0
        for query in queries {
            for candidate in candidates {
                best = max(best, FuzzyStringSimilarity.score(query, candidate))
            }
        }
        return best
    }

    private nonisolated static func matchReason(
        file: iTunesFileSearchInput,
        track: iTunesTrackResult,
        isTitleVersionMatch: Bool
    ) -> String {
        if file.normalizedTrackNumber == track.trackNumber {
            return "Track number + metadata"
        }

        if isTitleVersionMatch {
            return "Title version"
        }

        return "Metadata similarity"
    }

    private nonisolated static func titleSimilarity(_ lhs: String, _ rhs: String) -> Double {
        max(FuzzyStringSimilarity.score(lhs, rhs), titleVersionMatch(lhs, rhs) ? 0.98 : 0)
    }

    private nonisolated static func titleVersionMatch(_ lhs: String, _ rhs: String) -> Bool {
        let normalizedLHS = FuzzyStringSimilarity.normalize(lhs)
        let normalizedRHS = FuzzyStringSimilarity.normalize(rhs)
        guard !normalizedLHS.isEmpty, !normalizedRHS.isEmpty else { return false }
        guard normalizedLHS != normalizedRHS else { return true }

        let shorter = normalizedLHS.count <= normalizedRHS.count ? normalizedLHS : normalizedRHS
        let longer = normalizedLHS.count <= normalizedRHS.count ? normalizedRHS : normalizedLHS
        let shorterTokens = FuzzyStringSimilarity.tokens(in: shorter)

        guard shorter.count >= 12 || shorterTokens.count >= 3 else { return false }
        return FuzzyStringSimilarity.tokenSequenceContains(longer, sequence: shorter)
    }

    private nonisolated static func trackSort(_ lhs: iTunesTrackResult, _ rhs: iTunesTrackResult) -> Bool {
        if lhs.discNumber != rhs.discNumber { return lhs.discNumber < rhs.discNumber }
        if lhs.trackNumber != rhs.trackNumber { return lhs.trackNumber < rhs.trackNumber }
        return lhs.trackName < rhs.trackName
    }
}

enum iTunesClientError: LocalizedError {
    case emptyQuery
    case invalidCountry
    case failedToBuildURL
    case unsupportedLink
    case requestFailed(Int)
    case invalidResponseBody

    var errorDescription: String? {
        switch self {
        case .emptyQuery:
            return String(localized: "Enter something to search for.")
        case .invalidCountry:
            return String(localized: "Enter a two-letter store region code, such as US or GB.")
        case .failedToBuildURL:
            return String(localized: "This iTunes lookup couldn’t be started. Check the search details or link and try again.")
        case .unsupportedLink:
            return String(localized: "This link doesn't identify a supported album or song. Paste an Apple Music or iTunes album or song link.")
        case .requestFailed(let code):
            return String(localized: "This iTunes lookup couldn’t be completed. Try again later.\nDetails: HTTP \(code).")
        case .invalidResponseBody:
            return String(localized: "The lookup results from iTunes couldn’t be read. Try again later.")
        }
    }
}

protocol iTunesBrowserClient: Sendable {
    func search(matching query: iTunesSearchQuery, limit: Int) async throws -> iTunesSearchResults
    func albumDetail(collectionID: Int, country: String, language: iTunesCatalogLanguage?) async throws -> iTunesAlbumDetail
    func clearSessionDetailCache()
}

extension iTunesBrowserClient {
    nonisolated func clearSessionDetailCache() {}
}

nonisolated struct iTunesMultiFileSearchBudget: Sendable, Equatable {
    let maxTotalRequests: Int
    let maxEagerDetailLookups: Int
    let maxRepresentativeTrackQueries: Int
    let maxFallbackRepresentativeTrackQueries: Int
    let softTimeout: Duration

    static let `default` = iTunesMultiFileSearchBudget(
        maxTotalRequests: 12,
        maxEagerDetailLookups: 6,
        maxRepresentativeTrackQueries: 3,
        maxFallbackRepresentativeTrackQueries: 5,
        softTimeout: .seconds(20)
    )
}

nonisolated final class iTunesAlbumDetailCache: @unchecked Sendable {
    private struct Key: Hashable {
        let country: String
        let language: iTunesCatalogLanguage?
        let collectionID: Int
    }

    private let lock = NSLock()
    private var entries: [Key: iTunesAlbumDetail] = [:]

    func detail(
        for collectionID: Int,
        country: String,
        language: iTunesCatalogLanguage?
    ) -> iTunesAlbumDetail? {
        let key = Key(country: country.lowercased(), language: language, collectionID: collectionID)
        return lock.withLock { entries[key] }
    }

    func store(
        _ detail: iTunesAlbumDetail,
        for collectionID: Int,
        country: String,
        language: iTunesCatalogLanguage?
    ) {
        let key = Key(country: country.lowercased(), language: language, collectionID: collectionID)
        lock.withLock { entries[key] = detail }
    }

    func clear() {
        lock.withLock { entries.removeAll() }
    }
}

struct iTunesClient: iTunesBrowserClient, Sendable {
    static let requestTimeout: TimeInterval = 15

    private let session: URLSession
    private let multiFileSearchBudget: iTunesMultiFileSearchBudget
    private let detailCache: iTunesAlbumDetailCache

    nonisolated init(
        session: URLSession = .shared,
        multiFileSearchBudget: iTunesMultiFileSearchBudget = .default,
        detailCache: iTunesAlbumDetailCache = iTunesAlbumDetailCache()
    ) {
        self.session = session
        self.multiFileSearchBudget = multiFileSearchBudget
        self.detailCache = detailCache
    }

    nonisolated func clearSessionDetailCache() {
        detailCache.clear()
    }

    func search(matching query: iTunesSearchQuery, limit: Int = 25) async throws -> iTunesSearchResults {
        guard !query.isEmpty else { throw iTunesClientError.emptyQuery }

        switch query.mode {
        case .track:
            return .tracks(try await searchTracks(term: query.searchTerm, query: query, limit: limit))
        case .album:
            return .albums(try await searchAlbums(term: query.searchTerm, query: query, limit: limit))
        case .file:
            return try await searchFiles(matching: query, limit: limit)
        case .link:
            return try await searchByLink(query)
        case .upc:
            let detail = try await lookupUPC(query.upc, query: query)
            return .albums(detail.map { [$0.album] } ?? [])
        }
    }

    func albumDetail(collectionID: Int, country: String, language: iTunesCatalogLanguage?) async throws -> iTunesAlbumDetail {
        let normalized = try normalizedCountry(country)
        if let cached = detailCache.detail(for: collectionID, country: normalized, language: language) {
            return cached
        }

        let queryItems = try lookupItems(
            idName: "id",
            idValue: String(collectionID),
            country: normalized,
            includeSongs: true
        )
        let results = try await request(
            path: "/lookup",
            queryItems: queryItems,
            language: language
        )

        let album = results.compactMap(Self.albumResult(from:)).first
        let tracks = results.compactMap(Self.trackResult(from:)).sorted(by: Self.trackSort)

        guard let album else { throw iTunesClientError.invalidResponseBody }
        let detail = iTunesAlbumDetail(album: album, tracks: tracks, selectionMatchPreview: nil)
        detailCache.store(detail, for: collectionID, country: normalized, language: language)
        return detail
    }

    private func searchFiles(matching query: iTunesSearchQuery, limit: Int) async throws -> iTunesSearchResults {
        guard let summary = query.fileSelectionSummary else { throw iTunesClientError.emptyQuery }

        let budget = multiFileSearchBudget
        let softDeadline = ContinuousClock.now.advanced(by: budget.softTimeout)
        var requestsUsed = 0
        let normalizedStorefrontCountry = try normalizedCountry(query.country)

        func remainingSoftDuration() -> Duration? {
            let now = ContinuousClock.now
            guard now < softDeadline else { return nil }
            return softDeadline - now
        }

        func canSpendRequest() -> Bool {
            requestsUsed < budget.maxTotalRequests && remainingSoftDuration() != nil
        }

        if let collectionID = Int(summary.itunesAlbumIDCandidate) {
            let isCached = detailCache.detail(
                for: collectionID,
                country: normalizedStorefrontCountry,
                language: query.language
            ) != nil
            if isCached || canSpendRequest() {
                if !isCached { requestsUsed += 1 }
                do {
                    var detail = try await albumDetail(
                        collectionID: collectionID,
                        country: normalizedStorefrontCountry,
                        language: query.language
                    )
                    detail.selectionMatchPreview = iTunesAlbumMatcher.match(selection: summary, detail: detail)
                    return .albums([detail.album.withPreview(detail.selectionMatchPreview)])
                } catch is CancellationError {
                    throw CancellationError()
                } catch {
                    // A stale or region-incompatible stored album ID is a hint,
                    // not a terminal search failure. Fall through to text search.
                }
            }
        }

        if !summary.barcodeCandidate.isEmpty, canSpendRequest() {
            requestsUsed += 1
            do {
                if let detail = try await lookupUPC(summary.barcodeCandidate, query: query) {
                    var resolved = detail
                    resolved.selectionMatchPreview = iTunesAlbumMatcher.match(selection: summary, detail: resolved)
                    return .albums([resolved.album.withPreview(resolved.selectionMatchPreview)])
                }
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                // An unresolved UPC is also only a hint.
            }
        }

        if summary.isMultiFile {
            let discovery = try await albumCandidates(
                for: summary,
                query: query,
                limit: max(limit, 25),
                requestsUsed: &requestsUsed,
                maxTotalRequests: budget.maxTotalRequests,
                softDeadline: softDeadline
            )
            let prioritizedAlbums = Self.prioritizeAlbumCandidates(
                discovery.albums,
                hitsByID: discovery.hitsByID,
                summary: summary
            )
            var resultsByID: [Int: iTunesAlbumResult] = [:]
            var evidenceOrderByID: [Int: Int] = [:]
            for (index, album) in prioritizedAlbums.enumerated() {
                resultsByID[album.collectionID] = album
                evidenceOrderByID[album.collectionID] = index
            }

            for album in prioritizedAlbums.prefix(budget.maxEagerDetailLookups) {
                try Task.checkCancellation()
                if let cached = detailCache.detail(
                    for: album.collectionID,
                    country: normalizedStorefrontCountry,
                    language: query.language
                ) {
                    let preview = iTunesAlbumMatcher.match(selection: summary, detail: cached)
                    resultsByID[album.collectionID] = cached.album.withPreview(preview)
                    continue
                }

                guard let remaining = remainingSoftDuration(), requestsUsed < budget.maxTotalRequests else {
                    break
                }
                requestsUsed += 1
                do {
                    let fetched = try await Self.withSoftTimeout(remaining) {
                        try await self.albumDetail(
                            collectionID: album.collectionID,
                            country: normalizedStorefrontCountry,
                            language: query.language
                        )
                    }
                    guard let detail = fetched else {
                        // Soft timeout expired while enriching: keep all discovered
                        // candidates and any partial enrichments completed so far.
                        break
                    }
                    let preview = iTunesAlbumMatcher.match(selection: summary, detail: detail)
                    resultsByID[album.collectionID] = detail.album.withPreview(preview)
                } catch is CancellationError {
                    throw CancellationError()
                } catch {
                    try Task.checkCancellation()
                    resultsByID[album.collectionID] = album
                }
            }

            let sortedAlbums = Array(resultsByID.values).sorted { lhs, rhs in
                switch (lhs.selectionMatchScore, rhs.selectionMatchScore) {
                case (let lhsScore?, let rhsScore?):
                    if lhsScore != rhsScore { return lhsScore > rhsScore }
                case (_?, nil):
                    return true
                case (nil, _?):
                    return false
                case (nil, nil):
                    break
                }
                let lhsRank = evidenceOrderByID[lhs.collectionID] ?? Int.max
                let rhsRank = evidenceOrderByID[rhs.collectionID] ?? Int.max
                if lhsRank != rhsRank { return lhsRank < rhsRank }
                return lhs.trackCount > rhs.trackCount
            }
            return .albums(sortedAlbums)
        }

        let tracks = try await searchTracks(term: query.searchTerm, query: query, limit: max(limit, 50))
        guard let file = summary.files.first else { return .tracks(tracks) }
        return .tracks(iTunesAlbumMatcher.rerankTracks(tracks, file: file))
    }

    private struct AlbumCandidateDiscovery {
        let albums: [iTunesAlbumResult]
        let hitsByID: [Int: Int]
    }

    private func albumCandidates(
        for summary: iTunesFileSelectionSummary,
        query: iTunesSearchQuery,
        limit: Int,
        requestsUsed: inout Int,
        maxTotalRequests: Int,
        softDeadline: ContinuousClock.Instant
    ) async throws -> AlbumCandidateDiscovery {
        var albumsByID: [Int: iTunesAlbumResult] = [:]
        var hitsByID: [Int: Int] = [:]

        func append(_ albums: [iTunesAlbumResult]) {
            var seenInBatch = Set<Int>()
            for album in albums {
                if albumsByID[album.collectionID] == nil {
                    albumsByID[album.collectionID] = album
                }
                if seenInBatch.insert(album.collectionID).inserted {
                    hitsByID[album.collectionID, default: 0] += 1
                }
            }
        }

        func remainingSoftDuration() -> Duration? {
            let now = ContinuousClock.now
            guard now < softDeadline else { return nil }
            return softDeadline - now
        }

        requestsUsed += 1
        append(try await searchAlbums(term: query.searchTerm, query: query, limit: limit))

        let albumArtistTerm = [summary.albumCandidate, summary.albumArtistCandidate]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        if !albumArtistTerm.isEmpty,
           albumArtistTerm != query.searchTerm,
           requestsUsed < maxTotalRequests,
           let remaining = remainingSoftDuration() {
            requestsUsed += 1
            do {
                if albumsByID.isEmpty {
                    append(try await searchAlbums(term: albumArtistTerm, query: query, limit: min(limit, 25)))
                } else if let secondary = try await Self.withSoftTimeout(remaining, operation: {
                    try await self.searchAlbums(term: albumArtistTerm, query: query, limit: min(limit, 25))
                }) {
                    append(secondary)
                }
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                try Task.checkCancellation()
                // Keep the primary album search usable if a secondary recall query fails.
            }
        }

        let representativeLimit = albumsByID.isEmpty
            ? multiFileSearchBudget.maxFallbackRepresentativeTrackQueries
            : multiFileSearchBudget.maxRepresentativeTrackQueries
        let representativeFiles = representativeFilesForAlbumDiscovery(summary.files, maxCount: representativeLimit)
        for file in representativeFiles {
            try Task.checkCancellation()
            guard requestsUsed < maxTotalRequests, let remaining = remainingSoftDuration() else {
                break
            }
            let term = [file.title, file.artist, file.album]
                .filter { !$0.isEmpty }
                .joined(separator: " ")
            guard !term.isEmpty else { continue }

            requestsUsed += 1
            let tracks: [iTunesTrackResult]
            do {
                if albumsByID.isEmpty {
                    tracks = try await searchTracks(term: term, query: query, limit: 12)
                } else {
                    guard let partialTracks = try await Self.withSoftTimeout(remaining, operation: {
                        try await self.searchTracks(term: term, query: query, limit: 12)
                    }) else {
                        break
                    }
                    tracks = partialTracks
                }
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                try Task.checkCancellation()
                continue
            }
            var seenInTrackSearch = Set<Int>()
            for track in iTunesAlbumMatcher.rerankTracks(tracks, file: file) {
                guard let collectionID = track.collectionID else { continue }
                if seenInTrackSearch.insert(collectionID).inserted {
                    hitsByID[collectionID, default: 0] += 1
                }
                guard albumsByID[collectionID] == nil else { continue }
                albumsByID[collectionID] = iTunesAlbumResult(
                    collectionID: collectionID,
                    artistID: track.artistID,
                    collectionArtistID: track.collectionArtistID,
                    collectionName: track.collectionName,
                    artistName: track.artistName,
                    collectionArtistName: track.collectionArtistName,
                    trackCount: track.trackCount,
                    releaseDate: track.releaseDate,
                    primaryGenreName: track.primaryGenreName,
                    country: track.country,
                    copyright: track.copyright,
                    contentAdvisoryRating: track.contentAdvisoryRating,
                    collectionExplicitness: track.collectionExplicitness,
                    collectionViewURL: track.collectionViewURL,
                    artistViewURL: track.artistViewURL,
                    selectionMatchPreview: nil,
                    selectionMatchScore: nil
                )
            }
        }

        return AlbumCandidateDiscovery(albums: Array(albumsByID.values), hitsByID: hitsByID)
    }

    private nonisolated static func prioritizeAlbumCandidates(
        _ albums: [iTunesAlbumResult],
        hitsByID: [Int: Int],
        summary: iTunesFileSelectionSummary
    ) -> [iTunesAlbumResult] {
        let expectedTrackCount = max(
            summary.files.compactMap { $0.trackTotal > 0 ? $0.trackTotal : nil }.max() ?? 0,
            summary.files.count
        )

        func evidenceScore(for album: iTunesAlbumResult) -> Double {
            let albumScore: Double = summary.albumCandidate.isEmpty
                ? 0
                : FuzzyStringSimilarity.score(summary.albumCandidate, album.collectionName)
            let artistCandidate = summary.albumArtistCandidate
            let artistScore: Double = artistCandidate.isEmpty
                ? 0
                : max(
                    FuzzyStringSimilarity.score(artistCandidate, album.artistName),
                    FuzzyStringSimilarity.score(artistCandidate, album.collectionArtistName)
                )
            let trackCountScore: Double
            if album.trackCount > 0, expectedTrackCount > 0 {
                if album.trackCount == expectedTrackCount {
                    trackCountScore = 1.0
                } else if album.trackCount >= summary.files.count {
                    let delta = abs(album.trackCount - expectedTrackCount)
                    trackCountScore = max(0.2, 0.85 - Double(delta) * 0.03)
                } else {
                    trackCountScore = 0.1
                }
            } else {
                trackCountScore = 0
            }
            let hitBonus = min(Double(max(0, (hitsByID[album.collectionID] ?? 1) - 1)) * 0.05, 0.15)
            return albumScore * 0.50 + artistScore * 0.30 + trackCountScore * 0.15 + hitBonus
        }

        let scored = albums.map { ($0, evidenceScore(for: $0)) }
        return scored.sorted { lhs, rhs in
            if abs(lhs.1 - rhs.1) > 0.0001 {
                return lhs.1 > rhs.1
            }
            if lhs.0.trackCount != rhs.0.trackCount {
                return lhs.0.trackCount > rhs.0.trackCount
            }
            if lhs.0.collectionName != rhs.0.collectionName {
                return lhs.0.collectionName < rhs.0.collectionName
            }
            return lhs.0.collectionID < rhs.0.collectionID
        }.map(\.0)
    }

    private enum SoftTimeoutOutcome<Value: Sendable>: Sendable {
        case completed(Value)
        case timedOut
    }

    private nonisolated static func withSoftTimeout<Value: Sendable>(
        _ duration: Duration,
        operation: @escaping @Sendable () async throws -> Value
    ) async throws -> Value? {
        guard duration > .zero else { return nil }
        return try await withThrowingTaskGroup(of: SoftTimeoutOutcome<Value>.self) { group in
            group.addTask {
                .completed(try await operation())
            }
            group.addTask {
                try await Task.sleep(for: duration)
                return .timedOut
            }
            defer { group.cancelAll() }
            guard let first = try await group.next() else {
                return nil
            }
            switch first {
            case .completed(let value):
                return value
            case .timedOut:
                return nil
            }
        }
    }

    private func representativeFilesForAlbumDiscovery(
        _ files: [iTunesFileSearchInput],
        maxCount: Int
    ) -> [iTunesFileSearchInput] {
        guard maxCount > 0 else { return [] }
        let preferred = files.sorted {
            let lhsNumber = $0.normalizedTrackNumber ?? Int.max
            let rhsNumber = $1.normalizedTrackNumber ?? Int.max
            if lhsNumber != rhsNumber { return lhsNumber < rhsNumber }
            return $0.preferredDisplayTitle < $1.preferredDisplayTitle
        }

        var result: [iTunesFileSearchInput] = []
        for file in preferred {
            guard !file.title.isEmpty || !file.artist.isEmpty else { continue }
            result.append(file)
            if result.count >= maxCount { break }
        }
        return result
    }

    private func searchByLink(_ query: iTunesSearchQuery) async throws -> iTunesSearchResults {
        let parsed = try iTunesLinkParser.parse(query.link)

        switch parsed {
        case .album(let id):
            return .albums([try await albumDetail(collectionID: id, country: query.country, language: query.language).album])
        case .track(let id):
            let queryItems = try lookupItems(idName: "id", idValue: String(id), country: query.country, includeSongs: false)
            let results = try await request(
                path: "/lookup",
                queryItems: queryItems,
                language: query.language
            )
            return .tracks(results.compactMap(Self.trackResult(from:)))
        }
    }

    private func lookupUPC(_ upc: String, query: iTunesSearchQuery) async throws -> iTunesAlbumDetail? {
        let normalized = try normalizedCountry(query.country)
        let queryItems = try lookupItems(idName: "upc", idValue: upc.trimmedForiTunes, country: normalized, includeSongs: true)
        let results = try await request(
            path: "/lookup",
            queryItems: queryItems,
            language: query.language
        )
        let album = results.compactMap(Self.albumResult(from:)).first
        let tracks = results.compactMap(Self.trackResult(from:)).sorted(by: Self.trackSort)
        guard let album else { return nil }
        let detail = iTunesAlbumDetail(album: album, tracks: tracks, selectionMatchPreview: nil)
        detailCache.store(detail, for: album.collectionID, country: normalized, language: query.language)
        return detail
    }

    private func searchTracks(term: String, query: iTunesSearchQuery, limit: Int) async throws -> [iTunesTrackResult] {
        let results = try await request(
            path: "/search",
            queryItems: searchItems(term: term, country: query.country, entity: "song", limit: limit),
            language: query.language
        )
        return results.compactMap(Self.trackResult(from:))
    }

    private func searchAlbums(term: String, query: iTunesSearchQuery, limit: Int) async throws -> [iTunesAlbumResult] {
        let results = try await request(
            path: "/search",
            queryItems: searchItems(term: term, country: query.country, entity: "album", limit: limit),
            language: query.language
        )
        return results.compactMap(Self.albumResult(from:))
    }

    private func searchItems(term: String, country: String, entity: String, limit: Int) throws -> [URLQueryItem] {
        do {
            return try iTunesProviderURLBuilder.searchQueryItems(
                term: term,
                country: country,
                entity: entity,
                limit: limit
            )
        } catch CoreProviderRequestError.invalidCountry {
            throw iTunesClientError.invalidCountry
        } catch {
            throw iTunesClientError.failedToBuildURL
        }
    }

    private func lookupItems(idName: String, idValue: String, country: String, includeSongs: Bool) throws -> [URLQueryItem] {
        do {
            return try iTunesProviderURLBuilder.lookupQueryItems(
                idName: idName,
                idValue: idValue,
                country: country,
                includeSongs: includeSongs
            )
        } catch CoreProviderRequestError.invalidCountry {
            throw iTunesClientError.invalidCountry
        } catch {
            throw iTunesClientError.failedToBuildURL
        }
    }

    private func normalizedCountry(_ country: String) throws -> String {
        do {
            return try iTunesProviderURLBuilder.normalizedCountry(country)
        } catch {
            throw iTunesClientError.invalidCountry
        }
    }

    private func request(path: String, queryItems: [URLQueryItem], language: iTunesCatalogLanguage?) async throws -> [[String: Any]] {
        let url: URL
        do {
            url = try iTunesProviderURLBuilder.url(
                path: path,
                queryItems: queryItems,
                languageQueryItem: language?.queryItem
            )
        } catch {
            throw iTunesClientError.failedToBuildURL
        }
        let request = URLRequest(url: url, timeoutInterval: Self.requestTimeout)
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw iTunesClientError.invalidResponseBody }
        guard (200..<300).contains(http.statusCode) else { throw iTunesClientError.requestFailed(http.statusCode) }
        guard
            let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let results = root["results"] as? [[String: Any]]
        else {
            throw iTunesClientError.invalidResponseBody
        }
        return results
    }

    private static func trackResult(from raw: [String: Any]) -> iTunesTrackResult? {
        if let wrapperType = raw["wrapperType"] as? String, !wrapperType.isEmpty {
            guard wrapperType.caseInsensitiveCompare("track") == .orderedSame else { return nil }
        }
        guard let trackID = raw["trackId"] as? Int else { return nil }
        return iTunesTrackResult(
            trackID: trackID,
            collectionID: raw["collectionId"] as? Int,
            artistID: raw["artistId"] as? Int,
            collectionArtistID: raw["collectionArtistId"] as? Int,
            trackName: raw["trackName"] as? String ?? "",
            artistName: raw["artistName"] as? String ?? "",
            collectionArtistName: raw["collectionArtistName"] as? String ?? "",
            collectionName: raw["collectionName"] as? String ?? "",
            trackNumber: raw["trackNumber"] as? Int ?? 0,
            trackCount: raw["trackCount"] as? Int ?? 0,
            discNumber: raw["discNumber"] as? Int ?? 0,
            discCount: raw["discCount"] as? Int ?? 0,
            durationMilliseconds: raw["trackTimeMillis"] as? Int,
            releaseDate: normalizedDate(raw["releaseDate"] as? String),
            primaryGenreName: raw["primaryGenreName"] as? String ?? "",
            country: raw["country"] as? String ?? "",
            copyright: raw["copyright"] as? String ?? "",
            contentAdvisoryRating: raw["contentAdvisoryRating"] as? String ?? "",
            kind: raw["kind"] as? String ?? "",
            wrapperType: raw["wrapperType"] as? String ?? "",
            trackExplicitness: raw["trackExplicitness"] as? String ?? "",
            collectionExplicitness: raw["collectionExplicitness"] as? String ?? "",
            trackViewURL: (raw["trackViewUrl"] as? String).flatMap(URL.init(string:)),
            collectionViewURL: (raw["collectionViewUrl"] as? String).flatMap(URL.init(string:)),
            artistViewURL: (raw["artistViewUrl"] as? String).flatMap(URL.init(string:))
        )
    }

    private static func albumResult(from raw: [String: Any]) -> iTunesAlbumResult? {
        if let wrapperType = raw["wrapperType"] as? String, !wrapperType.isEmpty {
            guard wrapperType.caseInsensitiveCompare("collection") == .orderedSame else { return nil }
        } else if raw["trackId"] != nil {
            return nil
        }
        guard let collectionID = raw["collectionId"] as? Int else { return nil }
        return iTunesAlbumResult(
            collectionID: collectionID,
            artistID: raw["artistId"] as? Int,
            collectionArtistID: raw["collectionArtistId"] as? Int,
            collectionName: raw["collectionName"] as? String ?? "",
            artistName: raw["artistName"] as? String ?? "",
            collectionArtistName: raw["collectionArtistName"] as? String ?? "",
            trackCount: raw["trackCount"] as? Int ?? 0,
            releaseDate: normalizedDate(raw["releaseDate"] as? String),
            primaryGenreName: raw["primaryGenreName"] as? String ?? "",
            country: raw["country"] as? String ?? "",
            copyright: raw["copyright"] as? String ?? "",
            contentAdvisoryRating: raw["contentAdvisoryRating"] as? String ?? "",
            collectionExplicitness: raw["collectionExplicitness"] as? String ?? "",
            collectionViewURL: (raw["collectionViewUrl"] as? String).flatMap(URL.init(string:)),
            artistViewURL: (raw["artistViewUrl"] as? String).flatMap(URL.init(string:)),
            selectionMatchPreview: nil,
            selectionMatchScore: nil
        )
    }

    private static func normalizedDate(_ value: String?) -> String {
        guard let value, !value.isEmpty else { return "" }
        return String(value.prefix(10))
    }

    private static func trackSort(_ lhs: iTunesTrackResult, _ rhs: iTunesTrackResult) -> Bool {
        if lhs.discNumber != rhs.discNumber { return lhs.discNumber < rhs.discNumber }
        if lhs.trackNumber != rhs.trackNumber { return lhs.trackNumber < rhs.trackNumber }
        return lhs.trackName < rhs.trackName
    }
}

private extension iTunesAlbumResult {
    func withPreview(_ preview: iTunesAlbumMatchPreview?) -> iTunesAlbumResult {
        var copy = self
        copy.selectionMatchPreview = preview
        copy.selectionMatchScore = preview?.overallScore
        return copy
    }
}

nonisolated enum iTunesParsedLink: Equatable, Sendable {
    case album(Int)
    case track(Int)
}

nonisolated enum iTunesLinkParser {
    static func parse(_ rawValue: String) throws -> iTunesParsedLink {
        do {
            switch try iTunesProviderLinkParser.parse(rawValue) {
            case .album(let id):
                return .album(id)
            case .track(let id):
                return .track(id)
            }
        } catch {
            throw iTunesClientError.unsupportedLink
        }
    }
}

private extension String {
    nonisolated var trimmedForiTunes: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
