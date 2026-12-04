import AppKit
import Foundation
import XCTest
@testable import AudioMator

nonisolated final class MacOS15UICompatibilityTests: XCTestCase {
    @MainActor
    func testToolbarButtonOptionsUseMacOS15FallbacksAndPreserveMacOS26Symbols() throws {
        XCTAssertEqual(
            ToolbarButtonOption.renumberTracks.systemImage(macOS26Available: false, macOS15_4Available: true),
            "list.number"
        )
        XCTAssertEqual(
            ToolbarButtonOption.renumberTracks.systemImage(macOS26Available: true, macOS15_4Available: true),
            "list.number.badge.ellipsis"
        )

        XCTAssertEqual(
            ToolbarButtonOption.metadataEditor.systemImage(macOS26Available: false, macOS15_4Available: false),
            "square.and.pencil"
        )
        XCTAssertEqual(
            ToolbarButtonOption.metadataEditor.systemImage(macOS26Available: false, macOS15_4Available: true),
            "long.text.page.and.pencil"
        )
        XCTAssertEqual(
            ToolbarButtonOption.metadataEditor.systemImage(macOS26Available: true, macOS15_4Available: true),
            "long.text.page.and.pencil"
        )

        let expectedHostMacOS26: Bool
        if #available(macOS 26.0, *) {
            expectedHostMacOS26 = true
        } else {
            expectedHostMacOS26 = false
        }
        let expectedHostMacOS15_4: Bool
        if #available(macOS 15.4, *) {
            expectedHostMacOS15_4 = true
        } else {
            expectedHostMacOS15_4 = false
        }

        for option in ToolbarButtonOption.allCases {
            let liveSymbol = option.systemImage
            XCTAssertEqual(
                liveSymbol,
                option.systemImage(
                    macOS26Available: expectedHostMacOS26,
                    macOS15_4Available: expectedHostMacOS15_4
                )
            )
            XCTAssertNotNil(
                NSImage(systemSymbolName: liveSymbol, accessibilityDescription: nil),
                "Expected production toolbar symbol '\(liveSymbol)' to resolve on the current macOS host"
            )
        }

        let macOS15Symbols = ToolbarButtonOption.allCases.map {
            $0.systemImage(macOS26Available: false, macOS15_4Available: false)
        }
        XCTAssertEqual(
            Set(macOS15Symbols).count,
            macOS15Symbols.count,
            "Every toolbar option should remain visually distinct on macOS 15.0"
        )
        try assertAllSymbolsAvailableOnMacOS15_0(macOS15Symbols)
    }

    @MainActor
    func testMetadataBrowserSourcesUseMacOS15FallbackAndPreserveMacOS26Symbol() throws {
        XCTAssertEqual(
            MetadataBrowserSource.iTunes.symbolName(macOS26Available: false),
            "music.note.list"
        )
        XCTAssertEqual(
            MetadataBrowserSource.iTunes.symbolName(macOS26Available: true),
            "music.pages"
        )

        let expectedHostMacOS26: Bool
        if #available(macOS 26.0, *) {
            expectedHostMacOS26 = true
        } else {
            expectedHostMacOS26 = false
        }

        for source in MetadataBrowserSource.allCases {
            let liveSymbol = source.symbolName
            XCTAssertEqual(liveSymbol, source.symbolName(macOS26Available: expectedHostMacOS26))
            XCTAssertNotNil(
                NSImage(systemSymbolName: liveSymbol, accessibilityDescription: nil),
                "Expected production source symbol '\(liveSymbol)' to resolve on the current macOS host"
            )
        }

        let macOS15Symbols = MetadataBrowserSource.allCases.map {
            $0.symbolName(macOS26Available: false)
        }
        XCTAssertEqual(Set(macOS15Symbols).count, macOS15Symbols.count)
        try assertAllSymbolsAvailableOnMacOS15_0(macOS15Symbols)
    }

    func testMetadataConverterModesUseMacOS15FallbacksAndPreserveMacOS15_4Symbols() throws {
        XCTAssertEqual(
            MetadataConverterMode.filenameToMetadata.symbolName(macOS15_4Available: false),
            "character.textbox"
        )
        XCTAssertEqual(
            MetadataConverterMode.filenameToMetadata.symbolName(macOS15_4Available: true),
            "character.textbox.badge.sparkles"
        )

        XCTAssertEqual(
            MetadataConverterMode.textToMetadata.symbolName(macOS15_4Available: false),
            "square.and.pencil"
        )
        XCTAssertEqual(
            MetadataConverterMode.textToMetadata.symbolName(macOS15_4Available: true),
            "long.text.page.and.pencil"
        )

        let expectedHostMacOS15_4: Bool
        if #available(macOS 15.4, *) {
            expectedHostMacOS15_4 = true
        } else {
            expectedHostMacOS15_4 = false
        }

        for mode in MetadataConverterMode.allCases {
            let liveSymbol = mode.symbolName
            XCTAssertEqual(liveSymbol, mode.symbolName(macOS15_4Available: expectedHostMacOS15_4))
            XCTAssertNotNil(
                NSImage(systemSymbolName: liveSymbol, accessibilityDescription: nil),
                "Expected production converter mode symbol '\(liveSymbol)' to resolve on the current macOS host"
            )
        }

        let macOS15Symbols = MetadataConverterMode.allCases.map {
            $0.symbolName(macOS15_4Available: false)
        }
        XCTAssertEqual(Set(macOS15Symbols).count, macOS15Symbols.count)
        try assertAllSymbolsAvailableOnMacOS15_0(macOS15Symbols)
    }

    private func assertAllSymbolsAvailableOnMacOS15_0(_ symbolNames: [String]) throws {
        let availability = try Self.coreGlyphsMacOSAvailability()

        for symbolName in symbolNames {
            XCTAssertNotNil(
                NSImage(systemSymbolName: symbolName, accessibilityDescription: nil),
                "Expected SF Symbol '\(symbolName)' to exist"
            )

            let introducedVersion = try XCTUnwrap(
                availability[symbolName],
                "Expected SF Symbol '\(symbolName)' to appear in CoreGlyphs name_availability.plist"
            )
            XCTAssertLessThanOrEqual(
                introducedVersion,
                15.0,
                "SF Symbol '\(symbolName)' requires macOS \(introducedVersion), which exceeds macOS 15.0"
            )
        }
    }

    private static func coreGlyphsMacOSAvailability() throws -> [String: Double] {
        let url = URL(fileURLWithPath: "/System/Library/CoreServices/CoreGlyphs.bundle/Contents/Resources/name_availability.plist")
        let data = try Data(contentsOf: url)
        let plist = try XCTUnwrap(
            PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            "Expected CoreGlyphs name_availability.plist root dictionary"
        )
        let symbols = try XCTUnwrap(
            plist["symbols"] as? [String: String],
            "Expected 'symbols' map in CoreGlyphs name_availability.plist"
        )
        let releases = try XCTUnwrap(
            plist["year_to_release"] as? [String: [String: String]],
            "Expected 'year_to_release' map in CoreGlyphs name_availability.plist"
        )

        var result: [String: Double] = [:]
        result.reserveCapacity(symbols.count)
        for (symbol, year) in symbols {
            if let macOSVersion = releases[year]?["macOS"], let version = Double(macOSVersion) {
                result[symbol] = version
            }
        }
        XCTAssertFalse(result.isEmpty, "Expected non-empty macOS SF Symbol availability table")
        return result
    }
}
