import Foundation
import TagLibAudioMetadata
import XCTest
@testable import AudioMator

nonisolated final class UnknownFLACSampleCountTests: XCTestCase {
    @MainActor
    func testNativeFLACWithUnknownSampleCountImportsAndSaves() async throws {
        try await verifyRoundTrip(fileExtension: "flac")
    }

    @MainActor
    func testOggFLACWithUnknownSampleCountImportsAndSaves() async throws {
        try await verifyRoundTrip(fileExtension: "oga")
    }

    @MainActor
    func testOneSecondNativeAndOggFLACRecoverDurationAndPreserveEncodedAudio() async throws {
        for fileExtension in ["flac", "oga"] {
            try await verifyRoundTrip(
                fileExtension: fileExtension, fixtureName: "unknownSampleCountOneSecond", duration: 1
            )
        }
    }

    @MainActor
    func testTruncatedFirstFrameWithUnknownSampleCountCannotBeImportedOrWritten() async throws {
        let source = try Data(contentsOf: fixtureURL(named: "unknownSampleCountOneSecond", extension: "flac"))
        try Self.verifyUnknownCount(in: source, streamInfoOffset: 8)
        let frameOffset = try Self.nativeFrameOffset(in: source)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        // The encoded fixture's first frame is 382 bytes, including its CRC.
        for partialFrameLength in [19, 100, 165] {
            let url = directory.appendingPathComponent("partial-\(partialFrameLength).flac")
            let truncated = Data(source.prefix(frameOffset + partialFrameLength))
            try truncated.write(to: url)
            do {
                _ = try await AudioFile(url: url)
                XCTFail("Imported a FLAC with only \(partialFrameLength) bytes of its first frame")
            } catch {
                // Expected: no complete verified FLAC frame.
            }
            let version = try TagLibMetadataManager.fileVersion(at: url)
            XCTAssertThrowsError(try TagLibMetadataManager.applyMetadataPatch(
                MetadataPatch(fields: [.title: .text("Must not be written")]),
                to: url, expectedVersion: version
            ))
            XCTAssertEqual(try Data(contentsOf: url), truncated)
        }
    }

    private func fixtureURL(named name: String, extension fileExtension: String) throws -> URL {
        let bundle = Bundle(for: Self.self)
        return try XCTUnwrap(
            bundle.url(forResource: name, withExtension: fileExtension, subdirectory: "Fixtures/Audio")
                ?? bundle.url(forResource: name, withExtension: fileExtension)
        )
    }

    @MainActor
    private func verifyRoundTrip(
        fileExtension: String,
        fixtureName: String = "unknownSampleCount",
        duration: Double = 0.25
    ) async throws {
        let fixture = try fixtureURL(named: fixtureName, extension: fileExtension)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent(fixture.lastPathComponent)
        try FileManager.default.copyItem(at: fixture, to: url)

        let before = try Self.flacAudio(at: url)
        XCTAssertEqual(try TagLibMetadataManager.readSnapshot(from: url).basic.duration, duration, accuracy: 0.002)
        let file = try await AudioFile(url: url)
        XCTAssertEqual(file.duration, duration, accuracy: 0.002)
        let version = try XCTUnwrap(file.metadataFileVersion)

        let pipeline = TagLibAudioMetadataPipeline()
        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [file])
        viewModel.mergeQuickImportFiles([file])
        viewModel.setSelectedAudioIDs([file.id])
        viewModel.edit?.title = "Unknown sample count"
        viewModel.saveInspectorEdits()
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while viewModel.metadataSaveProgress != nil, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertNil(viewModel.metadataSaveProgress)
        XCTAssertFalse(viewModel.hasUnsavedInspectorChanges)
        let saved = try await AudioFile(url: url, id: file.id)
        XCTAssertEqual(saved.title, "Unknown sample count")
        XCTAssertEqual(saved.duration, duration, accuracy: 0.002)
        XCTAssertNotEqual(saved.metadataFileVersion, version)
        XCTAssertEqual(try Self.flacAudio(at: url), before)

        var staleEdit = SingleFileEditModel(from: file)
        staleEdit.title = "Stale revision"
        let savedBytes = try Data(contentsOf: url)
        XCTAssertThrowsError(try pipeline.writeReviewedMetadata(
            MetadataEditPayload(staleEdit, comparedTo: file), to: url, expectedVersion: version
        )) {
            guard case TagLibManagerError.fileChanged = $0 else { return XCTFail("Unexpected error: \($0)") }
        }
        XCTAssertEqual(try Data(contentsOf: url), savedBytes)
    }

    /// Reads STREAMINFO and encoded frames independently of the metadata adapter.
    private static func flacAudio(at url: URL) throws -> [Data] {
        let bytes = try Data(contentsOf: url)
        if url.pathExtension == "flac" {
            try verifyUnknownCount(in: bytes, streamInfoOffset: 8)
            let offset = try nativeFrameOffset(in: bytes)
            return [bytes.subdata(in: offset..<bytes.count)]
        } else {
            let packets = try oggPackets(in: bytes)
            let mapping = try XCTUnwrap(packets.first)
            XCTAssertEqual(mapping.prefix(5), Data([0x7F, 0x46, 0x4C, 0x41, 0x43]))
            try verifyUnknownCount(in: mapping, streamInfoOffset: 17)
            let headerCount = Int(mapping[7]) << 8 | Int(mapping[8])
            let frames = Array(packets.dropFirst(1 + headerCount))
            if !frames.isEmpty { return frames }
        }
        throw CocoaError(.fileReadCorruptFile)
    }

    private static func nativeFrameOffset(in bytes: Data) throws -> Int {
        guard bytes.starts(with: "fLaC".utf8) else { throw CocoaError(.fileReadCorruptFile) }
        var offset = 4
        while bytes.count - offset >= 4 {
            let last = bytes[offset] & 0x80 != 0
            let blockSize = bytes[(offset + 1)..<(offset + 4)].reduce(0) { ($0 << 8) | Int($1) }
            offset += 4 + blockSize
            if last, offset < bytes.count { return offset }
        }
        throw CocoaError(.fileReadCorruptFile)
    }

    private static func verifyUnknownCount(in bytes: Data, streamInfoOffset: Int) throws {
        // The low nibble and four following bytes are the 36-bit sample count.
        let offset = streamInfoOffset + 13
        guard bytes.count >= offset + 5 else { throw CocoaError(.fileReadCorruptFile) }
        XCTAssertEqual(bytes[offset] & 0x0F, 0)
        XCTAssertEqual(bytes[(offset + 1)..<(offset + 5)], Data(repeating: 0, count: 4))
    }

    private static func oggPackets(in bytes: Data) throws -> [Data] {
        var offset = 0
        var packet = Data()
        var packets: [Data] = []
        while offset < bytes.count {
            guard bytes.count - offset >= 27, bytes[offset..<(offset + 4)] == Data("OggS".utf8) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            let lacing = offset + 27
            let endOfLacing = lacing + Int(bytes[offset + 26])
            guard endOfLacing <= bytes.count else { throw CocoaError(.fileReadCorruptFile) }
            offset = endOfLacing
            for count in bytes[lacing..<endOfLacing] {
                let next = offset + Int(count)
                guard next <= bytes.count else { throw CocoaError(.fileReadCorruptFile) }
                packet.append(contentsOf: bytes[offset..<next])
                if count < 255 {
                    packets.append(packet)
                    packet = Data()
                }
                offset = next
            }
        }
        guard packet.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
        return packets
    }
}
