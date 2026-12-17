import Combine
import Foundation

@MainActor
final class MetadataFieldTransferStore: ObservableObject {
    @Published var source: MetadataExchangeField = .artist {
        didSet {
            if oldValue != source { allowLossyMultiValueCut = false }
        }
    }
    @Published var destination: MetadataExchangeField = .albumArtist {
        didSet {
            if oldValue != destination { allowLossyMultiValueCut = false }
        }
    }
    @Published var operation: MetadataFieldTransferOperation = .copy {
        didSet {
            if oldValue != operation { allowLossyMultiValueCut = false }
        }
    }
    @Published var allowLossyMultiValueCut: Bool = false

    func reset() {
        source = .artist
        destination = .albumArtist
        operation = .copy
        allowLossyMultiValueCut = false
    }
}
