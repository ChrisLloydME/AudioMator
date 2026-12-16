import CryptoKit
import Foundation

nonisolated struct EmbeddedArtworkSummary: Hashable, Sendable {
    let container: String
    let pictureType: String?
    let pictureTypeCode: Int?
    let mimeType: String
    let description: String?
    let content: ArtworkContentSummary
}

/// Identifies the complete image payload without retaining its encoded bytes.
nonisolated struct ArtworkContentSummary: Hashable, Sendable {
    let byteCount: Int
    let digest: SHA256.Digest

    init(_ data: Data) {
        byteCount = data.count
        digest = SHA256.hash(data: data)
    }
}
