import Foundation
import TagLibAudioMetadata

nonisolated enum MetadataFieldTransferOperation: String, CaseIterable, Identifiable, Sendable {
    case copy
    case cut

    var id: String { rawValue }

    var progressTitle: String {
        switch self {
        case .copy:
            return String(localized: "Copying Metadata")
        case .cut:
            return String(localized: "Moving Metadata")
        }
    }

    var title: String {
        switch self {
        case .copy:
            return String(localized: "Copy")
        case .cut:
            return String(localized: "Cut")
        }
    }
}

nonisolated enum MetadataFieldTransferPlanner {
    static let fields = MetadataExchangeField.allCases.filter(\.isWritableMetadataField)

    static func makePlan(
        source: MetadataExchangeField,
        destination: MetadataExchangeField,
        operation: MetadataFieldTransferOperation,
        targetFiles: [AudioFile],
        allowLossyMultiValueCut: Bool = false,
        projector: (any AudioMetadataPipeline)? = nil
    ) -> MetadataExchangeImportPlan {
        guard source.isWritableMetadataField, destination.isWritableMetadataField else {
            return MetadataExchangeImportPlan(
                validationMessage: String(localized: "Choose an editable source field and an editable destination field."),
                rows: []
            )
        }
        guard source != destination else {
            return MetadataExchangeImportPlan(
                validationMessage: String(localized: "Choose a destination field different from the source field."),
                rows: []
            )
        }

        var seenIDs: Set<AudioFile.ID> = []
        var rows: [MetadataExchangeImportPreviewRow] = []
        rows.reserveCapacity(targetFiles.count)
        for file in targetFiles where seenIDs.insert(file.id).inserted {
            if Task.isCancelled {
                return MetadataExchangeImportPlan(validationMessage: nil, rows: [])
            }
            rows.append(
                makeRow(
                    file: file,
                    source: source,
                    destination: destination,
                    operation: operation,
                    allowLossyMultiValueCut: allowLossyMultiValueCut,
                    projector: projector
                )
            )
        }
        return MetadataExchangeImportPlan(validationMessage: nil, rows: rows)
    }

    private static func makeRow(
        file: AudioFile,
        source: MetadataExchangeField,
        destination: MetadataExchangeField,
        operation: MetadataFieldTransferOperation,
        allowLossyMultiValueCut: Bool,
        projector: (any AudioMetadataPipeline)?
    ) -> MetadataExchangeImportPreviewRow {
        let sourceValues = source.orderedTransferValues(from: file)
        let isMultiValueSource = sourceValues.count > 1
        // Match the shared writer's text normalization in the preview. In
        // particular, whitespace-only sources must never erase a destination.
        let normalizedSourceValue = sourceValues.joined(separator: "; ")

        func row(
            status: MetadataExchangePreviewStatus,
            changes: [MetadataExchangeFieldChange] = [],
            message: String? = nil,
            entry: MetadataExchangeWriteEntry? = nil
        ) -> MetadataExchangeImportPreviewRow {
            MetadataExchangeImportPreviewRow(
                id: UUID(),
                fileID: file.id,
                fileName: file.url.lastPathComponent,
                externalRecord: "\(source.displayName) → \(destination.displayName)",
                status: status,
                changes: changes,
                issueMessage: message,
                writeEntry: entry
            )
        }

        if file.hasUnverifiedIndependentDateProjection,
           source.isIndependentDateField || destination.isIndependentDateField {
            return row(status: .parseError, message: String(localized: "These separate date fields couldn’t be verified in ID3v2.3 tags. Choose other fields to transfer."))
        }

        guard !sourceValues.isEmpty, !normalizedSourceValue.isEmpty else {
            return row(status: .unchanged, message: String(localized: "The source field is empty. This file will be skipped without changes."))
        }

        // Block lossy Cut by default when the source holds multiple separate
        // values and the destination stores only a single scalar value.
        if operation == .cut, isMultiValueSource, !destination.supportsMultiValueArray, !allowLossyMultiValueCut {
            let sourcePreview = MetadataExchangeField.formattedTransferPreviewValue(for: sourceValues)
            let destinationCurrent = MetadataExchangeField.formattedTransferPreviewValue(
                for: destination.orderedTransferValues(from: file)
            )
            let blockedChanges = [
                MetadataExchangeFieldChange(
                    field: destination,
                    currentValue: destinationCurrent,
                    importedValue: normalizedSourceValue,
                    willWrite: false
                ),
                MetadataExchangeFieldChange(
                    field: source,
                    currentValue: sourcePreview,
                    importedValue: "",
                    willWrite: false,
                    isExplicitRemoval: true
                )
            ]
            return row(
                status: .parseError,
                changes: blockedChanges,
                message: String(
                    localized: "\(source.displayName) contains \(sourceValues.count) separate values, but \(destination.displayName) stores a single value. Cut is blocked by default to avoid flattening and deleting the source entries. Use Copy instead, or confirm flattening into a single value."
                )
            )
        }

        // Resolve the destination as an independent field. Numeric destinations
        // receive one positive component: a transfer carries a value and can
        // never silently convert a copied text `0` into a deletion.
        var operations: [ExchangeResolvedOperation] = []
        let destinationDisplayValue: String
        let maximum = AudioFormatNumberBounds.componentMaximum(forFileExtension: file.url.pathExtension)

        if destination.isNumberField {
            switch MetadataExchangeNumberSpelling.parseComponent(normalizedSourceValue, maximum: maximum) {
            case .failure(let error):
                let message = error == .overflowsDeclaredMaximum
                    ? String(localized: "This destination field accepts one whole number from 1 to \(maximum). It can't accept a larger value or a number/total pair.")
                    : String(localized: "This destination field accepts one whole number from 1 to \(maximum). It can't accept a number/total pair.")
                return row(status: .parseError, message: message)
            case .success(.removal):
                return row(
                    status: .parseError,
                    message: String(localized: "This destination field accepts one whole number from 1 to \(maximum). Copying a zero would delete the destination instead of assigning a value.")
                )
            case .success(.value(let text, let value)):
                destinationDisplayValue = text
                operations.append(.setNumber(destination, value: value, literalText: text))
            }
        } else if destination.supportsMultiValueArray {
            let values: [String]
            if source.supportsMultiValueArray {
                guard let exact = source.exactTransferValues(from: file), !exact.isEmpty else {
                    return row(
                        status: .parseError,
                        message: String(localized: "The exact values in the source field couldn’t be verified.")
                    )
                }
                values = exact
            } else {
                values = sourceValues
            }
            for entry in values {
                if let validationMessage = destination.importedValueValidationMessage(entry) {
                    return row(status: .parseError, message: validationMessage)
                }
            }
            destinationDisplayValue = MetadataExchangeField.formattedTransferPreviewValue(for: values)
            operations.append(.setValues(destination, values: values))
        } else {
            let canonical = destination.canonicalImportedValue(normalizedSourceValue)
            if destination == .contentAdvisory, ContentAdvisory.fromMetadataText(canonical) == nil {
                return row(
                    status: .parseError,
                    message: String(localized: "For Content Advisory, enter a supported advisory label or a whole-number code from 0 to 255.")
                )
            }
            if let validationMessage = destination.importedValueValidationMessage(canonical) {
                return row(status: .parseError, message: validationMessage)
            }
            destinationDisplayValue = canonical
            operations.append(.setText(destination, text: canonical))
        }

        if operation == .cut {
            if source.isNumberField {
                operations.append(.removeNumber(source))
            } else {
                operations.append(.removeText(source))
            }
        }

        let intent = ExchangeResolvedIntent(
            operations: operations,
            locators: [:],
            isLocatorMode: false
        )
        let outcome = ExchangeWriteTranslator.makeFrozenWrite(
            from: file,
            intent: intent,
            projector: projector
        )

        switch outcome {
        case .unavailable(let message):
            return row(status: .sourceUnavailable, message: message)
        case .rejected(let message):
            return row(status: .parseError, message: message)
        case .unchanged:
            return row(
                status: .unchanged,
                changes: displayChanges(
                    intent: intent,
                    file: file,
                    effectiveFields: [],
                    destinationDisplayValue: destinationDisplayValue
                ),
                message: String(localized: "The destination already has this value. This file will be skipped without changes.")
            )
        case .executable(let frozen):
            let entry = MetadataExchangeWriteEntry(
                fileName: file.url.lastPathComponent,
                write: frozen.reviewedWrite,
                resolvedIntent: intent
            )
            return row(
                status: .ready,
                changes: displayChanges(
                    intent: intent,
                    file: file,
                    effectiveFields: frozen.payload.requestedFields,
                    destinationDisplayValue: destinationDisplayValue
                ),
                entry: entry
            )
        }
    }

    /// Returns changes in resolved-operation order (destination first, then the
    /// Cut source) so preview rows keep the existing transfer presentation.
    private static func displayChanges(
        intent: ExchangeResolvedIntent,
        file: AudioFile,
        effectiveFields: Set<MetadataFieldKey>,
        destinationDisplayValue: String
    ) -> [MetadataExchangeFieldChange] {
        intent.operations.map { operation in
            switch operation {
            case .setText(let field, _):
                return MetadataExchangeFieldChange(
                    field: field,
                    currentValue: MetadataExchangeField.formattedTransferPreviewValue(
                        for: field.orderedTransferValues(from: file)
                    ),
                    importedValue: destinationDisplayValue,
                    willWrite: effectiveFields.contains(field.semanticFieldKey ?? .title)
                )
            case .setValues(let field, let values):
                return MetadataExchangeFieldChange(
                    field: field,
                    currentValue: MetadataExchangeField.formattedTransferPreviewValue(
                        for: field.orderedTransferValues(from: file)
                    ),
                    importedValue: MetadataExchangeField.formattedTransferPreviewValue(for: values),
                    willWrite: effectiveFields.contains(field.semanticFieldKey ?? .title)
                )
            case .removeText(let field):
                return MetadataExchangeFieldChange(
                    field: field,
                    currentValue: MetadataExchangeField.formattedTransferPreviewValue(
                        for: field.orderedTransferValues(from: file)
                    ),
                    importedValue: "",
                    willWrite: effectiveFields.contains(field.semanticFieldKey ?? .title),
                    isExplicitRemoval: true
                )
            case .setNumber(let field, _, let literalText):
                return MetadataExchangeFieldChange(
                    field: field,
                    currentValue: field.value(from: file, index: 0, relativeBasePath: nil),
                    importedValue: literalText,
                    willWrite: effectiveFields.contains(field.semanticFieldKey ?? .title)
                )
            case .removeNumber(let field):
                return MetadataExchangeFieldChange(
                    field: field,
                    currentValue: field.value(from: file, index: 0, relativeBasePath: nil),
                    importedValue: "",
                    willWrite: effectiveFields.contains(field.semanticFieldKey ?? .title),
                    isExplicitRemoval: true
                )
            }
        }
    }
}

extension MetadataExchangeField {
    func fieldTransferValidationMessage(_ value: String) -> String? {
        // Number and total are independent fields here, unlike text/CSV pair imports.
        if self == .trackNumber || self == .discNumber {
            if MetadataExchangeField.trackTotal.importedValueValidationMessage(value) != nil {
                return String(localized: "This destination field accepts one whole number from 0 to 2147483647. It can't accept a number/total pair.")
            }
        }
        return importedValueValidationMessage(value)
    }
}
