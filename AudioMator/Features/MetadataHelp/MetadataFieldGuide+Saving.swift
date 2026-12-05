import Foundation
import TagLibAudioMetadata

extension MetadataFieldGuide.Entry {
    /// Help copy for the standard write path. The package registry supplies
    /// field types and common bounds. App-enforced editor bounds match
    /// `AudioFormatNumberBounds` and `MetadataEditorDraftKey.MP4RawRule`.
    nonisolated func savingNote(for family: MetadataNativeFamily) -> String? {
        guard let key, let schema else { return nil }
        if family == .matroska, !schema.targets(for: family).isEmpty {
            return String(localized: "Not editable in Matroska in AudioMator.")
        }
        if key == .custom {
            guard !schema.targets(for: family).isEmpty else { return nil }
            if family == .riffInfo {
                return String(localized: "Read-only in RIFF INFO. To add a custom field to a WAV file, use Metadata Editor to write to its ID3 tag.")
            }
            return String(localized: "In Metadata Editor, choose Add Field and enter a field name. Prefer a standard field if one fits.")
        }
        guard !schema.targets(for: family).isEmpty else { return nil }
        if family == .riffInfo {
            return String(localized: "Read-only in RIFF INFO. To edit this information in a WAV file, edit its ID3 tag where supported.")
        }
        if family == .id3v23, [.year, .standaloneDate, .releaseDate, .originalReleaseDate].contains(key) {
            return String(localized: "Existing ID3v2.3 date values are read-only in AudioMator.")
        }
        if schema.isRoleQualified {
            return String(localized: "Includes a role or instrument (for example, PERFORMER:GUITAR). Edit role-specific entries in Metadata Editor.")
        }
        if key == .rate || schema.capability(for: family) == .readOnly {
            return String(localized: "Displayed as read-only in AudioMator.")
        }

        switch key {
        case .track, .trackTotal, .disc, .discTotal:
            if family == .mp4 {
                let semanticMax = AudioFormatNumberBounds.mp4ComponentMaximum.formatted()
                // Matches MetadataEditorDraftKey.MP4RawRule.rawNumberPairMaximum (Int16.max).
                let rawMax = Int(Int16.max).formatted()
                switch key {
                case .track:
                    return String(localized: "Inspector: enter a whole number from 1 to \(semanticMax); clear to remove. Metadata Editor: shares trkn with Total Tracks—enter a number or pair such as 7/12 with each part from 0 to \(rawMax) (7 keeps the total; 7/0 clears it). If Metadata Editor prompts you to use the Inspector because of legacy numbering tags, edit and save there instead.")
                case .trackTotal:
                    return String(localized: "Inspector: enter a whole number from 1 to \(semanticMax); clear to remove. Metadata Editor: stored inside Track Number (trkn) as a pair such as 7/12 (0 to \(rawMax) per part, or /12 for total only). If Metadata Editor prompts you to use the Inspector because of legacy numbering tags, edit and save there instead.")
                case .disc:
                    return String(localized: "Inspector: enter a whole number from 1 to \(semanticMax); clear to remove. Metadata Editor: shares disk with Total Discs—enter a number or pair such as 1/2 with each part from 0 to \(rawMax) (1 keeps the total; 1/0 clears it). If Metadata Editor prompts you to use the Inspector because of legacy numbering tags, edit and save there instead.")
                case .discTotal:
                    return String(localized: "Inspector: enter a whole number from 1 to \(semanticMax); clear to remove. Metadata Editor: stored inside Disc Number (disk) as a pair such as 1/2 (0 to \(rawMax) per part, or /2 for total only). If Metadata Editor prompts you to use the Inspector because of legacy numbering tags, edit and save there instead.")
                default:
                    break
                }
            }
            let maximum = AudioFormatNumberBounds.int32ComponentMaximum.formatted()
            let range = String(localized: "Inspector: enter a whole number from 1 to \(maximum); clear to remove.")
            if family == .asf {
                return range + " " + String(localized: "WMA files need a number whenever a total is set—keep the number or clear both.")
            }
            return range + " " + String(localized: "Metadata Editor edits the raw tag directly.")
        case .grouping where family == .mp4:
            return String(localized: "To add a new MP4 Grouping, enable Grouping in Settings → Interface and edit it in the Inspector. Existing Grouping rows can also be edited or deleted in Metadata Editor, except mixed-case freeforms alongside Content Group (©grp) or another spelling.")
        case .contentGroup where family == .mp4:
            return String(localized: "Enable Content Group in Settings → Interface to edit it in the Inspector, or edit it in Metadata Editor. Stored in ©grp, separate from Grouping (----:com.apple.iTunes:GROUPING) and Work (©wrk).")
        case .artwork:
            return String(localized: "When your format supports artwork writes, add or fetch an image in the Inspector, or choose Clear Artwork to remove it. Saving replaces artwork with one cover per file.")
        case .explicitContent:
            return String(localized: "Inspector: choose Not Explicit, Explicit, Clean, or Unset. Metadata Editor: enter 0 (Not Explicit), 1 (Explicit), or 2 (Clean), or choose Delete Field to remove it.")
        case .itunesNorm, .itunesSMPB:
            return String(localized: "Keep the value created by iTunes or Apple Music. Changing or guessing it can affect playback.")
        default:
            break
        }

        let kinds = schema.acceptedPatchValueKinds
        if kinds == [.integer], let constraint = schema.integerConstraint {
            let maximum: Int
            switch (family, key) {
            case (.mp4, .bpm), (.mp4, .movementNumber), (.mp4, .movementCount):
                maximum = Int(Int16.max)
            case (.mp4, .tvEpisode), (.mp4, .tvSeason):
                // Matches MetadataEditorDraftKey.MP4RawRule.rawTVNumberMaximum (Int32.max).
                maximum = min(constraint.maximum, Int(Int32.max))
            case (.mp4, .itunesArtistID), (.mp4, .itunesGenreID):
                maximum = Int(UInt32.max)
            default:
                maximum = constraint.maximum
            }
            return String(localized: "Edit in Metadata Editor: enter a whole number from \(constraint.minimum.formatted()) to \(maximum.formatted()).")
        }
        if kinds == [.boolean] {
            if family == .mp4 {
                if key == .itunesHDVideo {
                    return String(localized: "Edit in Metadata Editor: enter 1 (or true/yes) to enable, or 0 (or false/no) to disable. Choose Delete Field to remove it.")
                }
                return String(localized: "Edit in Metadata Editor: enter 1 to enable or 0 to disable. Choose Delete Field to remove it.")
            }
            return String(localized: "Edit in Metadata Editor using this format’s stored flag value (typically 1 or 0). Choose Delete Field to remove it.")
        }
        if valueGuidance != nil {
            if key == .itunesPurchaseDate {
                if family == .mp4 {
                    return String(localized: "Edit in Metadata Editor by entering text directly in the native purd row. See Format and Examples above.")
                }
                if family == .id3v23 {
                    return String(localized: "Edit in Metadata Editor by entering text directly. See Format and Examples above.")
                }
                return String(localized: "Edit in Metadata Editor directly or with Choose Date…. See Format and Examples above.")
            }
            return String(localized: "Enter date text directly or use the date picker where available. See Format and Examples above.")
        }
        if family == .asf, kinds.contains(.values) {
            return String(localized: "Enter one text value at a time; multiple values can fail to save in WMA.")
        }
        if kinds.contains(.values) {
            return String(localized: "Enter text. In Metadata Editor, you can edit separate values individually when the tag supports multiple values.")
        }
        if kinds.contains(.text) {
            return String(localized: "Enter one text value. The Inspector trims leading and trailing spaces and line breaks.")
        }
        return nil
    }

    nonisolated var numberingSavingNote: String? {
        switch key {
        case .track, .trackTotal, .disc, .discTotal:
            String(localized: "If a stored number includes letters (such as A1), the Inspector can’t save changes to that number or total. Enter a whole number in the Inspector, or edit the raw tag in Metadata Editor.")
        default:
            nil
        }
    }

    nonisolated var trackerSavingNote: String? {
        switch key {
        case .title, .comment:
            String(localized: "XM, S3M, and IT module files can save text in their fixed-width headers; longer text may be limited by the file format.")
        case .trackerName:
            String(localized: "Editable in XM files (fixed-width header). Displayed as read-only in S3M and IT files.")
        default:
            nil
        }
    }
}
