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

                    MacSettingsSection(title: String(localized: "Safety and Reload")) {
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
            String(localized: "Applies when saving Inspector and Metadata Editor drafts. Non-conflicting edits are merged under either priority strategy. Track number and total tracks, disc number and total discs, and artwork are handled as groups."),
            String(localized: "Files are checked again before saving. If a file was replaced, cannot be read reliably, or changes again during saving, the save stops and your draft is kept. Preview-based tools and Clear All Metadata always require an unchanged revision."),
            String(localized: "Selected files are checked when AudioMator becomes active. Clean Inspector fields refresh automatically; unsaved drafts are preserved. Watched folders continue to rescan after folder changes. This setting controls saving, not continuous monitoring of every open file.")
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
            String(localized: "Automatically keeps changes to different fields. If both sides changed the same field and a safe merge cannot be verified, saving stops and your draft is kept so you can choose how to resolve it.")
        case .preferUserChanges:
            String(localized: "Automatically merges changes and uses your draft for conflicting fields. External edits to those fields may be overwritten; other disk changes are kept.")
        case .preferDiskChanges:
            String(localized: "Automatically merges changes and keeps the disk values for conflicting fields. Your edits to those fields are discarded, and the save report lists them.")
        case .requireReload:
            String(localized: "Stops saving whenever the file revision changes. Your draft is kept. Use Reload from Disk in the file menu before editing again, then reopen Metadata Editor if it is open.")
        }
    }
}
