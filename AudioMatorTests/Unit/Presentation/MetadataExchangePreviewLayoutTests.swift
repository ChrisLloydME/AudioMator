import AppKit
import SwiftUI
import XCTest
@testable import AudioMator

nonisolated final class MetadataExchangePreviewLayoutTests: XCTestCase {
    @MainActor
    func testFieldTransferSingleUnchangedRowTopAlignsInsideFullHeightCard() throws {
        let file = AudioFileTestFactory.make(
            url: URL(fileURLWithPath: "/tmp/The Weeknd - Hong Kong (feat. 王菲季候風).flac"),
            title: "The Weeknd",
            comment: "The Weeknd"
        )
        let plan = MetadataFieldTransferPlanner.makePlan(
            source: .title,
            destination: .comment,
            operation: .copy,
            targetFiles: [file]
        )

        let store = MetadataFieldTransferStore()
        store.source = .title
        store.destination = .comment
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

        // Exercise live AppKit layout cycles across window sizes.
        window.setContentSize(NSSize(width: 920, height: 720))
        pumpLayout(window: window, contentView: host)
        window.setContentSize(NSSize(width: 860, height: 720))
        pumpLayout(window: window, contentView: host)

        XCTAssertEqual(descendants(of: NSScrollView.self, in: host).count, 1)
        let row = try XCTUnwrap(descendants(of: ConverterPreviewRowView.self, in: host).first)
        XCTAssertGreaterThan(row.bounds.width, 700)
        XCTAssertLessThan(row.bounds.height, 200)
        XCTAssertGreaterThan(row.bounds.height, 0)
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

        XCTAssertTrue(descendants(of: NSScrollView.self, in: host).isEmpty)
        let row = try XCTUnwrap(descendants(of: ConverterPreviewRowView.self, in: host).first)
        XCTAssertEqual(row.bounds.width, 796, accuracy: 2)
        XCTAssertLessThan(row.bounds.height, 120)
        XCTAssertGreaterThan(row.bounds.height, 0)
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
                title: "Track \(index)",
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
            source: .title,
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

        let shortRow = try XCTUnwrap(descendants(of: ConverterPreviewRowView.self, in: shortHost).first)
        let longRow = try XCTUnwrap(descendants(of: ConverterPreviewRowView.self, in: longHost).first)
        let wideHeight = longRow.bounds.height
        XCTAssertGreaterThan(wideHeight, shortRow.bounds.height + 30)
        longWindow.setContentSize(NSSize(width: 640, height: 600))
        pumpLayout(window: longWindow, contentView: longHost)
        XCTAssertGreaterThan(longRow.bounds.height, wideHeight)

        let scrollViews = descendants(of: NSScrollView.self, in: manyHost)
        XCTAssertEqual(scrollViews.count, 1)
        let document = try XCTUnwrap(scrollViews.first?.documentView)
        XCTAssertGreaterThan(document.bounds.height, 450)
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

        XCTAssertTrue(descendants(of: NSScrollView.self, in: host).isEmpty)
        let row = try XCTUnwrap(descendants(of: ConverterPreviewRowView.self, in: host).first)
        XCTAssertEqual(row.bounds.width, 796, accuracy: 2)
        XCTAssertLessThan(row.bounds.height, 220)
        XCTAssertGreaterThan(row.bounds.height, 0)
    }

    @MainActor
    func testLargeConverterPreviewsUseThePageScrollViewAndBuildRowsLazily() throws {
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

        try assertLargePreviewUsesOuterScroll(in: importHost)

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

        try assertLargePreviewUsesOuterScroll(in: exportHost)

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
        let endOfPreview = "End of rename preview"
        var scrollToEnd: (() -> Void)?
        let renameHost = NSHostingView(
            rootView: ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        MetadataFilenameRenamePreviewList(rows: renameRows)
                            .frame(maxWidth: .infinity, minHeight: 300, alignment: .topLeading)
                        Color.clear.frame(height: 0).id(endOfPreview)
                    }
                }
                .onAppear {
                    scrollToEnd = { proxy.scrollTo(endOfPreview, anchor: .bottom) }
                }
            }
            .frame(width: 796, height: 640)
        )
        let renameWindow = makeLayoutWindow(contentView: renameHost, size: NSSize(width: 796, height: 640))
        defer { renameWindow.contentView = nil }

        try assertLargePreviewUsesOuterScroll(in: renameHost)

        try XCTUnwrap(scrollToEnd)()
        pumpLayout(window: renameWindow, contentView: renameHost)

        let lastFilename = try XCTUnwrap(descendants(of: NSTextField.self, in: renameHost).first {
            $0.stringValue == renameRows.last?.previewName
        })
        XCTAssertFalse(lastFilename.visibleRect.isEmpty)
    }

    @MainActor
    private func assertLargePreviewUsesOuterScroll(
        in host: NSView,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        let scrollViews = descendants(of: NSScrollView.self, in: host)
        XCTAssertEqual(scrollViews.count, 1, file: file, line: line)
        let document = try XCTUnwrap(scrollViews.first?.documentView, file: file, line: line)
        XCTAssertGreaterThan(document.bounds.height, 10_000, file: file, line: line)
        let renderedRows = descendants(of: ConverterPreviewRowView.self, in: host)
        XCTAssertGreaterThan(renderedRows.count, 0, file: file, line: line)
        XCTAssertLessThan(renderedRows.count, 100, file: file, line: line)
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
    private func descendants<T: NSView>(of type: T.Type, in root: NSView) -> [T] {
        let children = root.subviews.flatMap { descendants(of: type, in: $0) }
        guard let match = root as? T else { return children }
        return [match] + children
    }
}
