import AppKit
import SwiftUI
import XCTest
@testable import AudioMator

nonisolated final class MetadataExchangePreviewLayoutTests: XCTestCase {
    @MainActor
    func testFieldTransferSingleUnchangedRowTopAlignsInsideFullHeightCard() throws {
        let file = AudioFileTestFactory.make(
            url: URL(fileURLWithPath: "/tmp/The Weeknd - Hong Kong (feat. 王菲季候風).flac"),
            artist: "The Weeknd",
            albumArtist: "The Weeknd"
        )
        let plan = MetadataFieldTransferPlanner.makePlan(
            source: .artist,
            destination: .albumArtist,
            operation: .copy,
            targetFiles: [file]
        )

        let store = MetadataFieldTransferStore()
        store.source = .artist
        store.destination = .albumArtist
        store.operation = .copy

        let host = NSHostingView(
            rootView: MetadataFieldTransferDetailView(
                store: store,
                plan: plan,
                isPlanning: false,
                phaseMessage: nil,
                targetCount: 1,
                selectionSummaryText: "1 selected file",
                isApplying: false
            )
        )
        let window = makeLayoutWindow(contentView: host, size: NSSize(width: 860, height: 720))
        defer { window.contentView = nil }

        let container = try XCTUnwrap(findSubview(ofType: MetadataExchangePreviewContainerView.self, in: host))

        // Exercise live AppKit updateConstraints + layout display cycles and width resize.
        container.invalidateIntrinsicContentSize()
        pumpLayout(window: window, contentView: host)
        window.setContentSize(NSSize(width: 920, height: 720))
        pumpLayout(window: window, contentView: host)
        window.setContentSize(NSSize(width: 860, height: 720))
        pumpLayout(window: window, contentView: host)

        XCTAssertGreaterThan(container.bounds.width, 700)
        // White inner card preserves the Preview box's minimum height instead of shrinking.
        XCTAssertGreaterThanOrEqual(container.bounds.height, 240)
        // Rendered row stays compact and pinned to the top of the card.
        XCTAssertEqual(container.tableView.numberOfRows, 1)
        let rowRect = container.tableView.rect(ofRow: 0)
        XCTAssertLessThan(rowRect.height, 200)
        XCTAssertEqual(rowRect.minY, 0, accuracy: 1.0)
        let rowFrameInContainer = container.convert(rowRect, from: container.tableView)
        XCTAssertEqual(rowFrameInContainer.maxY, container.bounds.height, accuracy: 2.0)

        let cell = try XCTUnwrap(container.tableView.view(atColumn: 0, row: 0, makeIfNecessary: false))
        let group = try XCTUnwrap(findSubview(ofType: NSStackView.self, in: cell))
        let heading = try XCTUnwrap(group.arrangedSubviews.first)
        XCTAssertLessThan(heading.frame.height, 80)
    }

    @MainActor
    func testFieldTransferEmptySourceRowTopAlignsWithoutStretchingHeader() throws {
        let file = AudioFileTestFactory.make(
            url: URL(fileURLWithPath: "/tmp/EmptySource.flac"),
            artist: "",
            albumArtist: "The Weeknd"
        )
        let plan = MetadataFieldTransferPlanner.makePlan(
            source: .artist,
            destination: .albumArtist,
            operation: .copy,
            targetFiles: [file]
        )

        let host = NSHostingView(
            rootView: MetadataExchangeImportPreviewList(plan: plan, isFieldTransfer: true)
                .frame(maxWidth: .infinity, minHeight: 280, alignment: .topLeading)
                .frame(width: 796)
        )
        let window = makeLayoutWindow(contentView: host, size: NSSize(width: 796, height: 400))
        defer { window.contentView = nil }

        let container = try XCTUnwrap(findSubview(ofType: MetadataExchangePreviewContainerView.self, in: host))
        container.invalidateIntrinsicContentSize()
        pumpLayout(window: window, contentView: host)

        XCTAssertEqual(container.bounds.width, 796, accuracy: 2.0)
        XCTAssertGreaterThanOrEqual(container.bounds.height, 240)
        XCTAssertEqual(container.tableView.numberOfRows, 1)
        let rowRect = container.tableView.rect(ofRow: 0)
        XCTAssertLessThan(rowRect.height, 120)
        let rowFrameInContainer = container.convert(rowRect, from: container.tableView)
        XCTAssertEqual(rowFrameInContainer.maxY, container.bounds.height, accuracy: 2.0)

        let cell = try XCTUnwrap(container.tableView.view(atColumn: 0, row: 0, makeIfNecessary: false))
        let group = try XCTUnwrap(findSubview(ofType: NSStackView.self, in: cell))
        let heading = try XCTUnwrap(group.arrangedSubviews.first)
        XCTAssertLessThan(heading.frame.height, 80)
    }

    @MainActor
    func testFieldTransferManyRowsAndWrappedValuesExpandBeyondMinimumHeight() throws {
        let shortFile = AudioFileTestFactory.make(
            url: URL(fileURLWithPath: "/tmp/Short.flac"),
            artist: "Short",
            comment: "Old"
        )
        let longText = String(repeating: "Long wrapped metadata value ", count: 24)
        let longFile = AudioFileTestFactory.make(
            url: URL(fileURLWithPath: "/tmp/Long.flac"),
            artist: longText,
            comment: "Old"
        )
        let manyFiles = (1...5).map { index in
            AudioFileTestFactory.make(
                url: URL(fileURLWithPath: "/tmp/Track-\(index).flac"),
                artist: "Artist \(index)",
                albumArtist: "Old Album Artist \(index)"
            )
        }

        let shortPlan = MetadataFieldTransferPlanner.makePlan(
            source: .artist,
            destination: .comment,
            operation: .copy,
            targetFiles: [shortFile]
        )
        let longPlan = MetadataFieldTransferPlanner.makePlan(
            source: .artist,
            destination: .comment,
            operation: .copy,
            targetFiles: [longFile]
        )
        let manyPlan = MetadataFieldTransferPlanner.makePlan(
            source: .artist,
            destination: .albumArtist,
            operation: .copy,
            targetFiles: manyFiles
        )

        let shortHost = NSHostingView(
            rootView: MetadataExchangeImportPreviewList(plan: shortPlan, isFieldTransfer: true)
                .frame(maxWidth: .infinity, minHeight: 280, alignment: .topLeading)
                .frame(width: 796)
        )
        let shortWindow = makeLayoutWindow(contentView: shortHost, size: NSSize(width: 796, height: 600))
        defer { shortWindow.contentView = nil }

        let longHost = NSHostingView(
            rootView: MetadataExchangeImportPreviewList(plan: longPlan, isFieldTransfer: true)
                .frame(maxWidth: .infinity, minHeight: 280, alignment: .topLeading)
                .frame(width: 796)
        )
        let longWindow = makeLayoutWindow(contentView: longHost, size: NSSize(width: 796, height: 600))
        defer { longWindow.contentView = nil }

        let manyHost = NSHostingView(
            rootView: ScrollView {
                MetadataExchangeImportPreviewList(plan: manyPlan, isFieldTransfer: true)
                    .frame(maxWidth: .infinity, minHeight: 280, alignment: .topLeading)
            }
            .frame(width: 796, height: 600)
        )
        let manyWindow = makeLayoutWindow(contentView: manyHost, size: NSSize(width: 796, height: 600))
        defer { manyWindow.contentView = nil }

        let shortContainer = try XCTUnwrap(findSubview(ofType: MetadataExchangePreviewContainerView.self, in: shortHost))
        let longContainer = try XCTUnwrap(findSubview(ofType: MetadataExchangePreviewContainerView.self, in: longHost))
        let manyContainer = try XCTUnwrap(findSubview(ofType: MetadataExchangePreviewContainerView.self, in: manyHost))

        let shortHeight = shortContainer.tableView.rect(ofRow: 0).maxY
        let longHeight = longContainer.tableView.rect(ofRow: 0).maxY
        XCTAssertGreaterThan(longHeight, shortHeight + 30)
        XCTAssertGreaterThan(manyContainer.bounds.height, 450)
        let manyContentHeight = manyContainer.tableView.rect(ofRow: manyContainer.tableView.numberOfRows - 1).maxY
        XCTAssertGreaterThanOrEqual(manyContentHeight, manyContainer.bounds.height - 2.0)
    }

    @MainActor
    func testFilenameMetadataSingleRowTopAlignsInsideFullHeightCard() throws {
        let file = AudioFileTestFactory.make(
            url: URL(fileURLWithPath: "/tmp/Artist Name - Track Title.flac"),
            title: "Track Title",
            artist: "Artist Name"
        )
        let plan = makeFilenameMetadataPlan(
            template: "{{artist}} - {{title}}",
            targetFiles: [file],
            replaceUnderscoresWithSpaces: false
        )

        let host = NSHostingView(
            rootView: FilenameMetadataPreviewList(plan: plan)
                .frame(maxWidth: .infinity, minHeight: 300, alignment: .topLeading)
                .frame(width: 796)
        )
        let window = makeLayoutWindow(contentView: host, size: NSSize(width: 796, height: 420))
        defer { window.contentView = nil }

        let container = try XCTUnwrap(findSubview(ofType: MetadataFilenamePreviewContainerView.self, in: host))
        container.invalidateIntrinsicContentSize()
        pumpLayout(window: window, contentView: host)

        XCTAssertEqual(container.bounds.width, 796, accuracy: 2.0)
        XCTAssertGreaterThanOrEqual(container.bounds.height, 260)
        XCTAssertEqual(container.tableView.numberOfRows, 1)
        let rowRect = container.tableView.rect(ofRow: 0)
        XCTAssertLessThan(rowRect.height, 220)
        let rowFrameInContainer = container.convert(rowRect, from: container.tableView)
        XCTAssertEqual(rowFrameInContainer.maxY, container.bounds.height, accuracy: 2.0)

        let cell = try XCTUnwrap(container.tableView.view(atColumn: 0, row: 0, makeIfNecessary: false))
        let group = try XCTUnwrap(findSubview(ofType: NSStackView.self, in: cell))
        let heading = try XCTUnwrap(group.arrangedSubviews.first)
        XCTAssertLessThan(heading.frame.height, 80)
    }

    @MainActor
    func testLargeConverterPreviewsVirtualizeRowCreationAndCapViewportHeight() throws {
        let count = 2_000
        let files = (0..<count).map { index in
            AudioFileTestFactory.make(
                url: URL(fileURLWithPath: "/tmp/am048/track-\(index).flac"),
                title: "Track \(index)",
                artist: "Artist \(index)",
                albumArtist: "Old Album Artist \(index)",
                includeDefaultFileFingerprint: false
            )
        }

        // 1. Metadata Exchange / Field Transfer Import preview (2,000 rows)
        let importPlan = MetadataFieldTransferPlanner.makePlan(
            source: .artist,
            destination: .albumArtist,
            operation: .copy,
            targetFiles: files
        )
        let importHost = NSHostingView(
            rootView: ScrollView {
                MetadataExchangeImportPreviewList(plan: importPlan, isFieldTransfer: true)
                    .frame(maxWidth: .infinity, minHeight: 280, alignment: .topLeading)
            }
            .frame(width: 796, height: 640)
        )
        let importWindow = makeLayoutWindow(contentView: importHost, size: NSSize(width: 796, height: 640))
        defer { importWindow.contentView = nil }

        let importContainer = try XCTUnwrap(findSubview(ofType: MetadataExchangePreviewContainerView.self, in: importHost))
        XCTAssertEqual(importContainer.tableView.numberOfRows, count)
        XCTAssertTrue(importContainer.scrollView.hasVerticalScroller)
        XCTAssertEqual(
            importContainer.intrinsicContentSize.height,
            ConverterVirtualizedPreviewTableContainerView.maximumViewportHeight,
            accuracy: 1.0
        )
        XCTAssertLessThanOrEqual(
            importContainer.bounds.height,
            ConverterVirtualizedPreviewTableContainerView.maximumViewportHeight + 2.0
        )
        XCTAssertGreaterThan(importContainer.createdRowViewCount, 0)
        XCTAssertLessThan(
            importContainer.createdRowViewCount,
            100,
            "Import preview must virtualize rows instead of instantiating all \(count) rows (created \(importContainer.createdRowViewCount))"
        )

        // 2. Text Export preview (2,000 rows)
        let exportPlan = MetadataExchangePlanner.makeTextExportPlan(
            template: "{{artist}} - {{title}}",
            targetFiles: files
        )
        let exportHost = NSHostingView(
            rootView: ScrollView {
                MetadataTextExportPreviewList(plan: exportPlan)
                    .frame(maxWidth: .infinity, minHeight: 280, alignment: .topLeading)
            }
            .frame(width: 796, height: 640)
        )
        let exportWindow = makeLayoutWindow(contentView: exportHost, size: NSSize(width: 796, height: 640))
        defer { exportWindow.contentView = nil }

        let exportContainer = try XCTUnwrap(findSubview(ofType: MetadataExchangePreviewContainerView.self, in: exportHost))
        XCTAssertEqual(exportContainer.tableView.numberOfRows, count)
        XCTAssertLessThan(
            exportContainer.createdRowViewCount,
            100,
            "Text export preview must virtualize rows (created \(exportContainer.createdRowViewCount))"
        )

        // 3. Rename preview (2,000 rows)
        let renameRows = files.enumerated().map { index, file in
            FileRenamePreviewRow(
                id: file.id,
                currentName: file.url.lastPathComponent,
                previewName: "Renamed-\(index).flac",
                sourceURL: file.url,
                destinationURL: file.url.deletingLastPathComponent().appendingPathComponent("Renamed-\(index).flac"),
                expectedFileFingerprint: nil,
                status: .ready
            )
        }
        let renameHost = NSHostingView(
            rootView: ScrollView {
                MetadataFilenameRenamePreviewList(rows: renameRows)
                    .frame(maxWidth: .infinity, minHeight: 300, alignment: .topLeading)
            }
            .frame(width: 796, height: 640)
        )
        let renameWindow = makeLayoutWindow(contentView: renameHost, size: NSSize(width: 796, height: 640))
        defer { renameWindow.contentView = nil }

        let renameContainer = try XCTUnwrap(findSubview(ofType: MetadataFilenamePreviewContainerView.self, in: renameHost))
        XCTAssertEqual(renameContainer.tableView.numberOfRows, count)
        XCTAssertLessThan(
            renameContainer.createdRowViewCount,
            100,
            "Rename preview must virtualize rows (created \(renameContainer.createdRowViewCount))"
        )
    }

    @MainActor
    private func makeLayoutWindow(contentView: NSView, size: NSSize) -> NSWindow {
        let frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        contentView.frame = frame
        window.contentView = contentView
        pumpLayout(window: window, contentView: contentView)
        return window
    }

    @MainActor
    private func pumpLayout(window: NSWindow, contentView: NSView) {
        for _ in 0..<3 {
            window.updateConstraintsIfNeeded()
            window.layoutIfNeeded()
            contentView.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.02))
        }
    }

    @MainActor
    private func findSubview<T: NSView>(ofType type: T.Type, in root: NSView) -> T? {
        if let match = root as? T {
            return match
        }
        for child in root.subviews {
            if let match = findSubview(ofType: type, in: child) {
                return match
            }
        }
        return nil
    }
}
