import Foundation
import TagLibAudioMetadata
import UniformTypeIdentifiers

enum AudioFormatSupport {
    nonisolated private static let supportSnapshot: AudioFormatSupportSnapshot = {
        AudioFormatSupportCore.snapshot(
            readableExtensions: TagLibMetadataManager.readableExtensions,
            writableExtensions: TagLibMetadataManager.writableExtensions,
            capabilities: TagLibMetadataManager.formatCapabilities.map { capability in
                AudioFormatCapabilityCore(
                    extensions: capability.extensions,
                    isWritable: capability.isWritable,
                    canWriteArtwork: capability.canWriteArtwork,
                    writableFieldKeys: Set(
                        MetadataFieldKey.allCases.compactMap { field in
                            capability.writeSupport(for: field) == .unsupported ? nil : field.rawValue
                        }
                    )
                )
            }
        )
    }()

    nonisolated private static let orderedSupportedExtensions: [String] = {
        supportSnapshot.orderedReadableExtensions
    }()

    nonisolated private static let orderedWritableExtensions: [String] = {
        Array(supportSnapshot.metadataWritableExtensions)
    }()

    nonisolated private static let orderedArtworkWritableExtensions: [String] = {
        Array(supportSnapshot.artworkWritableExtensions)
    }()

    nonisolated static let readableExtensions: Set<String> = Set(orderedSupportedExtensions)
    nonisolated static let metadataWritableExtensions: Set<String> = Set(orderedWritableExtensions)
    nonisolated static let artworkWritableExtensions: Set<String> = Set(orderedArtworkWritableExtensions)
    nonisolated static let mp4MetadataExtensions = Set(
        TagLibMetadataManager.formatCapabilities
            .filter { $0.identifier == "mp4" }
            .flatMap(\.extensions)
            .map { $0.lowercased() }
    )

    nonisolated static func writableMetadataFields(for fileExtension: String) -> Set<MetadataFieldKey>? {
        guard let rawKeys = supportSnapshot.writableFieldKeysByExtension[fileExtension.lowercased()] else {
            return nil
        }
        return Set(rawKeys.compactMap(MetadataFieldKey.init(rawValue:)))
    }

    nonisolated static let openPanelContentTypes: [UTType] = {
        var seenIdentifiers = Set<String>()

        return orderedSupportedExtensions.compactMap { ext in
            guard let type = UTType(filenameExtension: ext) else {
                return nil
            }

            guard seenIdentifiers.insert(type.identifier).inserted else {
                return nil
            }

            return type
        }
    }()
}
