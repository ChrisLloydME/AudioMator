import SwiftUI

struct ConflictSettingsTab: View {
    @AppStorage private var policyRawValue: String

    init(defaults: UserDefaults) {
        _policyRawValue = AppStorage(
            wrappedValue: MetadataConflictPolicy.mergeNonConflicting.rawValue,
            MetadataConflictPolicy.defaultsKey,
            store: defaults
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "Conflict Handling"))
                        .font(.title3.weight(.semibold))

                    Text(String(localized: "Choose how AudioMator handles files that change on disk while you have unsaved edits."))
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 20) {
                    MacSettingsSection(title: String(localized: "When edited files change on disk")) {
                        Picker(String(localized: "When edited files change on disk"), selection: policyBinding) {
                            Text(String(localized: "Merge non-conflicting changes (Recommended)"))
                                .tag(MetadataConflictPolicy.mergeNonConflicting)
                            Text(String(localized: "Prefer my changes"))
                                .tag(MetadataConflictPolicy.preferUserChanges)
                            Text(String(localized: "Prefer disk changes"))
                                .tag(MetadataConflictPolicy.preferDiskChanges)
                            Text(String(localized: "Require manual reload"))
                                .tag(MetadataConflictPolicy.requireReload)
                        }
                        .pickerStyle(.radioGroup)
                        .labelsHidden()
                        .accessibilityLabel(String(localized: "When edited files change on disk"))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity, alignment: .leading)

                        sectionDivider

                        Text(explanation)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("conflictPolicyExplanation")
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    MacSettingsSection(title: String(localized: "How Saving and Reloading Work")) {
                        ForEach(Array(safetyNotes.enumerated()), id: \.offset) { index, note in
                            Text(note)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            if index < safetyNotes.count - 1 {
                                sectionDivider
                            }
                        }
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 28)
            .frame(maxWidth: 760, alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .audiomatorScrollEdgeEffect(.soft, for: .vertical)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var sectionDivider: some View {
        Divider()
            .padding(.horizontal, 18)
            .overlay(Color(nsColor: .audiomatorSeparator).opacity(0.28))
    }

    private var safetyNotes: [String] {
        [
            String(localized: "Applies when you save changes from the Inspector or Metadata Editor. Even when you choose “Prefer my changes” or “Prefer disk changes”, edits to different fields are still combined. Track number and total tracks, disc number and total discs, and artwork are each treated as a single group."),
            String(localized: "Automatic merging requires matching audio-content continuity tokens. Supported layouts include FLAC (including ID3v2-prefixed files), MP3, MP4/M4A with AAC or ALAC, Ogg Vorbis or Opus, WAV, and AIFF. If AudioMator can’t verify the audio layout, or the file changed before it could capture the original token, use Reload from Disk."),
            String(localized: "AudioMator checks the file again immediately before replacing it. If that check finds that the file changed or can’t be verified, saving stops and your unsaved edits are kept. Another app can still change the file between the final check and replacement. Tools with a preview and Clear All Metadata require the reviewed file revision."),
            String(localized: "When you switch back to AudioMator, it checks the selected files for updates. Unedited fields in the Inspector refresh automatically, while your unsaved edits stay intact. Watched folders rescan when files are added, removed, or renamed; if you edit an existing file’s tags in another app, you may need to refresh the list manually. This setting only controls how changes are saved—it doesn’t continuously watch every open file.")
        ]
    }

    private var policyBinding: Binding<MetadataConflictPolicy> {
        Binding(
            get: { MetadataConflictPolicy(rawValue: policyRawValue) ?? .mergeNonConflicting },
            set: { policyRawValue = $0.rawValue }
        )
    }

    private var explanation: String {
        switch policyBinding.wrappedValue {
        case .mergeNonConflicting:
            String(localized: "For formats with an audio-content continuity token, automatically keeps changes to different fields. If both sides changed the same field, the format does not provide a continuity token, or a safe merge cannot be verified, saving stops and your draft is kept.")
        case .preferUserChanges:
            String(localized: "For formats with an audio-content continuity token, automatically merges changes and uses your draft for conflicting fields. External edits to those fields may be overwritten; formats without a continuity token stop and require Reload from Disk.")
        case .preferDiskChanges:
            String(localized: "For formats with an audio-content continuity token, automatically merges changes and keeps the disk values for conflicting fields, listing discarded draft fields in the save report. Formats without a continuity token stop and require Reload from Disk.")
        case .requireReload:
            String(localized: "Stops saving whenever the file revision changes. Your draft is kept. Use Reload from Disk in the file menu before editing again, then reopen Metadata Editor if it is open.")
        }
    }
}
