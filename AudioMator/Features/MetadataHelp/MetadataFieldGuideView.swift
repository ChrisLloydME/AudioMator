import SwiftUI
import AppKit
import TagLibAudioMetadata

struct MetadataFieldGuideView: View {
    static let windowID = "metadata-field-guide"
    /// Use the actual localized labels at the system body size, including row
    /// insets and the scrollbar, rather than guessing from character counts.
    static var preferredSidebarWidth: CGFloat {
        let font = NSFont.preferredFont(forTextStyle: .body)
        let longest = MetadataFieldGuide.entries.map {
            ($0.title as NSString).size(withAttributes: [.font: font]).width
        }.max() ?? 0
        return max(320, ceil(longest) + 64)
    }

    @State private var query = ""
    @State private var selection: String? = MetadataFieldKey.title.rawValue
    @State private var genreCatalog = try? iTunesStoreGenreCatalog.bundled()
    @State private var genreNavigationPath: [iTunesStoreGenreCatalog.MediaCategory] = []

    private var results: [MetadataFieldGuide.Entry] {
        MetadataFieldGuide.entries.filter { $0.matches(query) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                ForEach(results) { entry in
                    Text(entry.title)
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)
                        .tag(entry.id)
                }
            }
            .listStyle(.sidebar)
            .audiomatorScrollEdgeEffect(.soft, for: .vertical)
            .overlay {
                if results.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .navigationSplitViewColumnWidth(min: 300, ideal: Self.preferredSidebarWidth, max: max(520, Self.preferredSidebarWidth))
            .searchable(text: $query, placement: .sidebar, prompt: Text("Search"))
        } detail: {
            NavigationStack(path: $genreNavigationPath) {
                Group {
                    if let entry = results.first(where: { $0.id == selection }) {
                        detail(entry)
                    } else {
                        ContentUnavailableView(
                            "Choose a Field", systemImage: "text.book.closed",
                            description: Text("Select a field from the sidebar to see what it means, where AudioMator stores it, and how to edit it.")
                        )
                    }
                }
                .navigationTitle("Metadata Field Guide")
                .navigationDestination(for: iTunesStoreGenreCatalog.MediaCategory.self) { category in
                    if let genreCatalog {
                        iTunesStoreGenreMediaDetailView(catalog: genreCatalog, category: category)
                    } else {
                        ContentUnavailableView("Genre Catalog Unavailable", systemImage: "exclamationmark.triangle")
                            .navigationTitle(category.name)
                    }
                }
            }
        }
        .onChange(of: query) { _, _ in
            if !results.contains(where: { $0.id == selection }) { selection = results.first?.id }
        }
        .onChange(of: selection) { _, _ in
            genreNavigationPath.removeAll()
        }
        .frame(minWidth: 840, minHeight: 480)
    }

    private func detail(_ entry: MetadataFieldGuide.Entry) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(entry.title).font(.largeTitle).accessibilityAddTraits(.isHeader)
                    Text(entry.purpose).font(.body)
                }

                if entry.key == .itunesGenreID {
                    iTunesStoreGenreSection(catalog: genreCatalog)
                }

                if let guidance = entry.valueGuidance {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Format and Examples").font(.headline).accessibilityAddTraits(.isHeader)
                        GroupBox {
                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(Array(guidance.examples.enumerated()), id: \.element.id) { index, example in
                                    if index > 0 {
                                        Divider()
                                    }
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(example.value)
                                            .font(.system(.body, design: .monospaced))
                                        Text(example.note)
                                            .font(.callout)
                                            .foregroundStyle(.secondary)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                            .padding(8)
                        }
                        Text(guidance.formatNote)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Editing in AudioMator").font(.headline).accessibilityAddTraits(.isHeader)
                        Text(guidance.editingSummary)
                            .font(.body)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(guidance.pickerAvailabilityNote)
                            .font(.body)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(guidance.sharedEditingNote)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if entry.key != nil {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Where This Field Is Stored").font(.headline).accessibilityAddTraits(.isHeader)
                        Text("A listed storage location shows how a field maps to that format, not that every file is editable. Check each format’s note below for limits. Clear a text field in the Inspector by leaving it empty, or choose Delete Field in Metadata Editor.")
                            .foregroundStyle(.secondary)
                        if let note = entry.numberingSavingNote {
                            Text(note).fixedSize(horizontal: false, vertical: true)
                        }
                        GroupBox {
                            Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 12) {
                                GridRow {
                                    Text("Tag Format").font(.headline)
                                    Text("Stored Field and How to Edit").font(.headline)
                                }
                                Divider().gridCellColumns(2)
                                ForEach(MetadataNativeFamily.allCases, id: \.self) { family in
                                    GridRow(alignment: .top) {
                                        Text(familyTitle(family)).fontWeight(.medium)
                                        VStack(alignment: .leading, spacing: 4) {
                                            let targets = entry.schema?.targets(for: family) ?? []
                                            ForEach(Array(targets.enumerated()), id: \.offset) { _, target in
                                                Text(nativeName(target)).font(.system(.body, design: .monospaced))
                                            }
                                            Text(entry.savingNote(for: family) ?? availability(entry, family: family))
                                                .font(.callout)
                                                .foregroundStyle(.secondary)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .fixedSize(horizontal: false, vertical: true)
                                    }
                                    if family != MetadataNativeFamily.allCases.last {
                                        Divider().gridCellColumns(2)
                                    }
                                }
                                if let note = entry.trackerSavingNote {
                                    Divider().gridCellColumns(2)
                                    GridRow(alignment: .top) {
                                        Text("Tracker Modules").fontWeight(.medium)
                                        Text(note)
                                            .font(.callout)
                                            .foregroundStyle(.secondary)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                            .padding(8)
                        }
                        Text("Tag formats depend on the file’s actual tags, not just its filename extension. MP3 and some WAV, AIFF, and DSD files use ID3; FLAC and supported Ogg files use Vorbis Comment; WMA uses ASF. WAV files can contain both ID3 and RIFF INFO (read-only here).")
                            .foregroundStyle(.secondary)
                    }
                }

                let resolvedSources = entry.resolvedSources
                VStack(alignment: .leading, spacing: 8) {
                    Text("Learn More").font(.headline).accessibilityAddTraits(.isHeader)
                    Text(
                        resolvedSources.count > 1
                            ? "This guide works offline. Selecting a link below opens the official reference in your default browser; AudioMator’s own storage and editing rules are described above."
                            : "This guide works offline. Selecting the link below opens the official reference in your default browser; AudioMator’s own storage and editing rules are described above."
                    )
                        .foregroundStyle(.secondary)
                    ForEach(resolvedSources) { source in
                        Link(destination: source.url) {
                            Label(source.title, systemImage: "arrow.up.right.square")
                        }
                        .help("Opens this reference in your default browser")
                    }
                }
            }
            .textSelection(.enabled)
            .frame(maxWidth: 720, alignment: .leading)
            .padding(28)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .audiomatorScrollEdgeEffect(.soft, for: .vertical)
    }

    private func nativeName(_ target: MetadataNativeTarget) -> String {
        switch target.storage {
        case .userTextFrame: return "TXXX (\(target.nativeIdentity))"
        case .mp4Freeform: return "----:com.apple.iTunes:\(target.nativeIdentity)"
        default:
            let component = target.numberComponent.map { $0 == .number ? String(localized: "number") : String(localized: "total") }
            return target.nativeIdentity + (component.map { " (\($0))" } ?? "")
        }
    }

    private func availability(_ entry: MetadataFieldGuide.Entry, family: MetadataNativeFamily) -> String {
        guard entry.schema?.targets(for: family).isEmpty == false else {
            return String(localized: "Not supported in this tag format.")
        }
        return String(localized: "Editable if the file’s tag supports it.")
    }

    private func familyTitle(_ family: MetadataNativeFamily) -> String {
        switch family {
        case .id3v23: "ID3v2.3"
        case .id3v24: "ID3v2.4"
        case .mp4: "MP4 / M4A"
        case .vorbisComment: "Vorbis Comment / FLAC"
        case .apev2: "APEv2"
        case .asf: "ASF / WMA"
        case .riffInfo: "RIFF INFO"
        case .matroska: "Matroska"
        }
    }
}

struct MetadataFieldGuideCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(after: .help) {
            Button {
                openWindow(id: MetadataFieldGuideView.windowID)
            } label: {
                Label("Metadata Field Guide", systemImage: "text.book.closed")
                    .labelStyle(.titleAndIcon)
            }
        }
    }
}
