import SwiftUI
import TagLibAudioMetadata

struct MetadataFieldEntrySheet: View {
    let context: MetadataFieldEditorContext
    /// Returns the store outcome. The sheet stays open with an inline message when
    /// the commit is rejected (stale session/draft or an empty change list).
    let onSave: (String, [String]) -> MetadataFieldCommitOutcome

    @Environment(\.dismiss) private var dismiss

    @State private var fieldKey: String
    @State private var selectedMappingKey: String?
    @State private var draft: MetadataFieldValueDraft
    @State private var commitError: String?

    init(
        context: MetadataFieldEditorContext,
        onSave: @escaping (String, [String]) -> MetadataFieldCommitOutcome
    ) {
        self.context = context
        self.onSave = onSave
        _fieldKey = State(initialValue: context.key ?? "")
        _draft = State(initialValue: MetadataFieldValueDraft(context: context))
    }

    private var trimmedFieldKey: String {
        fieldKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var writeKey: String {
        context.resolvedWriteKey(input: trimmedFieldKey, selectedMappingKey: selectedMappingKey)
    }

    private struct DateScope: Equatable {
        let key: String
        let elementID: UUID?
    }

    @ViewBuilder
    private var dateButton: some View {
        if let eligibility = MetadataDatePickerEligibilityResolver.metadataEditorEligibility(
            rawKey: writeKey, targets: context.targets
        ) {
            let title = MetadataFieldGuide.displayName(for: eligibility.fieldKey)
            MetadataDatePickerButton(
                scope: DateScope(key: writeKey, elementID: draft.selectedElementID),
                title: title,
                value: selectedTextBinding.wrappedValue,
                format: eligibility.destinationFormat,
                onApply: { scope, value in
                    guard writeKey == scope.key, draft.selectedElementID == scope.elementID else { return }
                    selectedTextBinding.wrappedValue = value
                }
            ) {
                Label(String(localized: "Choose Date…"), systemImage: "calendar")
            }
            .fixedSize()
            .help(String(localized: "Choose \(title)"))
            .accessibilityLabel(Text("Choose \(title)"))
        }
    }

    private var canSave: Bool {
        switch context.mode {
        case .add:
            return !trimmedFieldKey.isEmpty && draft.canCommit
        case .edit:
            return !isEditingBlocked && draft.canCommit
        }
    }

    private var titleText: String {
        switch context.mode {
        case .add:
            return L10n.string("Add Metadata Field")
        case .edit:
            return L10n.string("Edit Metadata Field")
        }
    }

    private var descriptionText: String? {
        switch context.mode {
        case .add:
            return L10n.string("Choose an AudioMator field or enter a custom field name.")
        case .edit:
            if context.isScopedToMatchingFiles {
                if context.isMixed {
                    return String(localized: "Values differ across files that match this row. Enter replacement values for those files.")
                }
                return String(localized: "Only files that match this row will be updated.")
            }
            if context.isMixed {
                return L10n.string("Selected files currently contain different values. Add the replacement values; saving replaces the whole value list on every selected file.")
            }
            if draft.emptyStartReason == .existingEmptyArray {
                return L10n.string("This field currently has no values. Add a value to replace the empty list, or use Delete Field to remove the key.")
            }
            return nil
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(titleText)
                    .font(.title3)
                    .fontWeight(.semibold)

                if let descriptionText {
                    Text(descriptionText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if context.mode == .add {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Field")
                        .font(.headline)

                    MacSearchDropdownField(
                        text: fieldKey,
                        placeholder: L10n.string("For example: Album or Release Date"),
                        accessibilityLabel: L10n.string("Field"),
                        suggestions: { query in
                            MetadataFieldSuggestion.allSupported
                                .filter { $0.matches(query: query) }
                                .map { .init(id: $0.canonicalKey, title: $0.displayName, detail: $0.detailText) }
                        },
                        onTextChange: { newValue in
                            selectedMappingKey = nil
                            fieldKey = newValue
                        },
                        onSelect: { suggestion in
                            fieldKey = suggestion.title
                            selectedMappingKey = suggestion.id
                            return true
                        }
                    )
                    .frame(height: 24)
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Field")
                        .font(.headline)

                    Text(context.displayName)
                        .font(.system(size: 13, weight: .medium))
                        .textSelection(.enabled)
                        .lineLimit(2)
                        .truncationMode(.tail)
                        .help(context.displayName)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            valueEditorArea
                .disabled(isEditingBlocked)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            if let commitError {
                Text(commitError)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            HStack(spacing: 8) {
                Spacer()

                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button(context.mode == .add ? "Add" : "Save") {
                    commit()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!canSave)
            }
        }
        .padding(20)
        .frame(width: 820, height: 540)
    }

    private var requiresInspectorForNumbering: Bool {
        if case .legacyNumbering = context.mp4RawRule { return true }
        return context.requiresInspectorForPair
    }

    private var isEditingBlocked: Bool {
        requiresInspectorForNumbering || context.isBlockedMixedCaseMP4Freeform
    }

    private var legacyNumberingGuidance: String {
        String(localized: "These MP4 files contain legacy numbering tags. Edit or clear the number and total in the Inspector so they are saved together.")
    }

    private func mixedCaseFreeformGuidance(atomKey: String) -> String {
        String(localized: "“\(atomKey)” can’t be edited or removed while another Year/Date or Content Group/Grouping tag exists in this MP4 file.")
    }

    private var valueEditorArea: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 8) {
                Text("Value")
                    .font(.headline)
                    .fixedSize()

                if draft.elements.count > 1 {
                    valuePicker
                }

                Spacer(minLength: 12)

                dateButton

                Button("Add Value") {
                    draft.addValue()
                }
                .fixedSize()

                if draft.elements.count > 1 {
                    Button("Remove Value") {
                        guard let selectedElementID = draft.selectedElementID else { return }
                        draft.removeValue(id: selectedElementID)
                    }
                    .fixedSize()
                }
            }

            if context.isBlockedMixedCaseMP4Freeform, let key = context.key {
                Text(mixedCaseFreeformGuidance(atomKey: MetadataEditorDraftKey.storageKey(for: key)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let rule = context.mp4RawRule {
                Text(mp4RawValueGuidance(rule))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            MetadataFieldValueEditor(
                text: selectedTextBinding,
                placeholder: context.isMixed && !context.isScopedToMatchingFiles
                    ? L10n.string("Type the value to apply to all selected files.")
                    : L10n.string("Enter the metadata value")
            )
            .accessibilityLabel("Metadata Value")
        }
    }

    private var valuePicker: some View {
        let selection = Binding(
            get: { draft.selectedElementID },
            set: { id in
                if let id { draft.select(id) }
            }
        )
        return Picker("Value", selection: selection) {
            ForEach(Array(draft.elements.enumerated()), id: \.element.id) { index, element in
                Text("\(index + 1). \(valuePreview(element.text))")
                    .tag(Optional(element.id))
            }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .accessibilityLabel(Text("Value"))
        .frame(maxWidth: 320, alignment: .leading)
    }

    private func valuePreview(_ text: String) -> String {
        guard !text.isEmpty else { return MetadataRawValueDisplay.emptyValuePlaceholder }
        let limit = 32
        let prefix = text.prefix(limit)
        let preview = MetadataRawValueDisplay.compactElementText(String(prefix))
        return prefix.endIndex == text.endIndex ? preview : preview + "…"
    }

    private var selectedTextBinding: Binding<String> {
        Binding(
            get: {
                guard let selectedElementID = draft.selectedElementID else { return "" }
                return draft.text(for: selectedElementID) ?? ""
            },
            set: { newValue in
                if let selectedElementID = draft.selectedElementID {
                    draft.setText(newValue, for: selectedElementID)
                } else if !newValue.isEmpty {
                    // Mixed selections and existing empty arrays start with no
                    // selected element so an unchanged confirmation stays a no-op;
                    // typing directly creates the first replacement value.
                    draft.addValue(text: newValue)
                }
            }
        )
    }

    private func commit() {
        commitError = nil
        let fieldKey = context.fieldKeyForSubmission(input: trimmedFieldKey, selectedMappingKey: selectedMappingKey)
        let outcome = onSave(fieldKey, draft.values)
        switch outcome {
        case .applied, .noChange:
            dismiss()
        case .rejected(let rejection):
            commitError = message(for: rejection)
        }
    }

    private func message(for rejection: MetadataFieldCommitRejection) -> String {
        switch rejection {
        case .emptyValueList:
            return L10n.string("Add at least one value, or use Delete Field to remove the entire field.")
        case .emptyKey:
            return L10n.string("Choose a field or enter a field name.")
        case .staleDraft:
            return L10n.string("The editor changed before this field could be saved. Close and reopen the field.")
        case .mp4GroupingRequiresInspector:
            return String(localized: "For MP4 Grouping, enable Grouping in Settings → Interface and edit it in the Inspector. To edit Content Group here, choose Content Group.")
        case .mp4PairedTotalRequiresCombinedNumber(let field):
            if field == .discTotal {
                return String(localized: "MP4 files store Total Discs inside Disc Number (for example, 1/2). Edit Disc Number, or use Total Discs in the Inspector.")
            }
            return String(localized: "MP4 files store Total Tracks inside Track Number (for example, 7/12). Edit Track Number, or use Total Tracks in the Inspector.")
        case .mp4LegacyNumberingRequiresInspector:
            return legacyNumberingGuidance
        case .invalidNativeValue(let field):
            if field == .explicitContent {
                return String(localized: "Enter 0 for Not Explicit, 1 for Explicit, or 2 for Clean. Use Delete Field to clear the value.")
            }
            return String(localized: "Enter a valid value for this native MP4 field. Use Delete Field to clear the value.")
        case .invalidMP4RawValue(let rule):
            return mp4RawValueGuidance(rule)
        case .mp4MixedCaseFreeformBlocked(let atomKey):
            return mixedCaseFreeformGuidance(atomKey: atomKey)
        case .mp4SemanticWriteCannotPreserveWhitespace(let field):
            let name = MetadataFieldGuide.displayName(for: field)
            return String(localized: "Saving \(name) on this MP4 file can’t preserve leading or trailing spaces. Remove the extra spaces to save this value.")
        case .mp4SemanticWriteWouldModifyExistingAtom(let field, let atomKey):
            let name = MetadataFieldGuide.displayName(for: field)
            return String(localized: "Saving \(name) on this MP4 file isn’t supported while both “\(atomKey)” and another Year/Date or Content Group/Grouping tag are present, because saving \(name) would remove “\(atomKey)”.")
        case .mp4CannotCombineCollidingEditWithRawKeys(let keys):
            let labels = ListFormatter.localizedString(byJoining: keys.map {
                MetadataEditorDraftRows.displayName(for: $0, targets: context.targets)
            })
            return String(localized: "On this MP4 file, changes to Year/Date or Content Group/Grouping can’t be saved in the same step as \(labels). Save one change first, then apply the other.")
        }
    }

    private func mp4RawValueGuidance(_ rule: MetadataEditorDraftKey.MP4RawRule) -> String {
        if context.requiresInspectorForPair { return legacyNumberingGuidance }
        switch rule {
        case .numberPair:
            return String(localized: "Enter a whole number or a pair such as 8/12, with each part from 0 to 32,767. Enter 8 to keep the total or 8/0 to clear it. For values up to 65,535, edit in the Inspector.")
        case .integer(let maximum):
            return String(localized: "Enter one whole number from 0 to \(maximum.formatted()).")
        case .legacyNumbering:
            return legacyNumberingGuidance
        }
    }
}
