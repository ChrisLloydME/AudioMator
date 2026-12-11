import Foundation
import TagLibAudioMetadata

/// Keeps native MP4 rows distinct from an exact raw key with the same label.
/// NUL is invalid in a PropertyMap key. These identities stay in the draft
/// and are translated to field IDs before building a package write.
nonisolated enum MetadataEditorDraftKey {
    /// Storage-backed identities for MP4 fields whose native atom and iTunes
    /// freeform collide under the same upstream TagLib PropertyMap key
    /// (`GROUPING` projects both `©grp` and `----:com.apple.iTunes:*GROUPING*`;
    /// `DATE` projects both `©day` and `----:com.apple.iTunes:*DATE*`).
    ///
    /// Freeform cases preserve the exact on-disk atom key (including description
    /// casing) so mixed-case variants and multiple spellings stay distinct.
    enum MP4StorageKey: Hashable, Sendable {
        case contentGroup
        case grouping(atomKey: String)
        case year
        case standaloneDate(atomKey: String)

        static let iTunesFreeformPrefix = "----:com.apple.iTunes:"
        static let canonicalGroupingAtomKey = "----:com.apple.iTunes:GROUPING"
        static let canonicalDateAtomKey = "----:com.apple.iTunes:DATE"

        static var canonicalGrouping: Self { .grouping(atomKey: canonicalGroupingAtomKey) }
        static var canonicalStandaloneDate: Self { .standaloneDate(atomKey: canonicalDateAtomKey) }

        var atomKey: String {
            switch self {
            case .contentGroup: "©grp"
            case .grouping(let atomKey): atomKey
            case .year: "©day"
            case .standaloneDate(let atomKey): atomKey
            }
        }

        var draftKey: String { "\0" + atomKey }

        init?(draftKey: String) {
            guard draftKey.hasPrefix("\0") else { return nil }
            self.init(atomKey: String(draftKey.dropFirst()))
        }

        init?(atomKey: String) {
            switch atomKey {
            case "©grp":
                self = .contentGroup
            case "©day":
                self = .year
            default:
                guard atomKey.hasPrefix(Self.iTunesFreeformPrefix) else { return nil }
                let description = String(atomKey.dropFirst(Self.iTunesFreeformPrefix.count))
                switch description.uppercased() {
                case "GROUPING":
                    self = .grouping(atomKey: atomKey)
                case "DATE":
                    self = .standaloneDate(atomKey: atomKey)
                default:
                    return nil
                }
            }
        }

        init?(mp4CanonicalField field: MetadataFieldKey) {
            switch field {
            case .contentGroup: self = .contentGroup
            case .year: self = .year
            default: return nil
            }
        }

        var field: MetadataFieldKey {
            switch self {
            case .contentGroup: .contentGroup
            case .grouping: .grouping
            case .year: .year
            case .standaloneDate: .standaloneDate
            }
        }

        var collidingPropertyMapKey: String {
            switch self {
            case .contentGroup, .grouping: "GROUPING"
            case .year, .standaloneDate: "DATE"
            }
        }

        /// True for native four-character atoms (`©grp`, `©day`) that may
        /// batch-fill across multiple MP4 files without creating freeforms.
        var isNativeAtom: Bool {
            switch self {
            case .contentGroup, .year: true
            case .grouping, .standaloneDate: false
            }
        }

        /// True for exact uppercase iTunes freeforms addressed by package
        /// semantic writes (`----:com.apple.iTunes:GROUPING` / `DATE`).
        var isCanonicalFreeform: Bool {
            switch self {
            case .grouping(let atomKey): atomKey == Self.canonicalGroupingAtomKey
            case .standaloneDate(let atomKey): atomKey == Self.canonicalDateAtomKey
            case .contentGroup, .year: false
            }
        }

        var isMixedCaseFreeform: Bool {
            !isNativeAtom && !isCanonicalFreeform
        }
    }

    enum MP4WriteRejection: Equatable, Sendable {
        case mixedCaseCollidingFreeformUnavailable(atomKey: String)
        case semanticWriteCannotPreserveWhitespace(MetadataFieldKey)
        case semanticWriteWouldModifyExistingAtom(field: MetadataFieldKey, atomKey: String)
        case invalidSemanticValue(MetadataFieldKey)
        case cannotCombineCollidingFieldWithRawEdit(incompatibleKeys: [String])
        case invalidDraftKey
    }

    enum MP4WritePlanResult: Sendable {
        case unchanged
        case raw(RawMetadataPatch)
        case mp4Editor(native: [MetadataFieldKey: MetadataPatchValue], raw: RawMetadataPatch)
        case mp4SemanticFields([MetadataFieldKey: MetadataPatchValue])
        case rejected(MP4WriteRejection)
    }

    static func native(_ atomKey: String) -> String { "\0" + atomKey }

    static func atomKey(for key: String) -> String? {
        key.hasPrefix("\0") ? String(key.dropFirst()) : nil
    }

    static func storageKey(for draftKey: String) -> String {
        atomKey(for: draftKey) ?? draftKey
    }

    /// Reads exact `©grp`, `©day`, and case-preserving `----:com.apple.iTunes:`
    /// `GROUPING`/`DATE` freeform atoms from `structured.mp4Atoms`.
    static func mp4StorageValuesByKey(
        in atoms: [StructuredMP4Atom]
    ) -> [MP4StorageKey: [String]] {
        var result: [MP4StorageKey: [String]] = [:]
        for atom in atoms where !atom.remove {
            guard let storage = MP4StorageKey(atomKey: atom.key) else { continue }
            let values = atom.values.isEmpty ? [atom.value] : atom.values
            result[storage, default: []].append(contentsOf: values)
        }
        return result
    }

    /// True when a mixed-case `GROUPING` or `DATE` iTunes freeform shares its
    /// PropertyMap family with `©grp`/`©day` or another freeform spelling in
    /// the same file. TagLibAudioMetadata 0.8.4 has no version-guarded API to
    /// edit or remove such an atom in place without touching its sibling or
    /// creating a duplicate uppercase freeform.
    static func isBlockedMixedCaseMP4Freeform(
        _ storage: MP4StorageKey,
        in propertyMap: RawMetadataValueMap
    ) -> Bool {
        guard storage.isMixedCaseFreeform else { return false }
        let familyKey = storage.collidingPropertyMapKey
        return propertyMap.keys.contains { key in
            guard let other = MP4StorageKey(draftKey: key) else { return false }
            return other.collidingPropertyMapKey == familyKey && other != storage
        }
    }

    /// Canonical MP4 PropertyMap key for fields outside `editableMP4Fields`
    /// whose default suggestion key (`propertyMapKeys.first`) aliases a native
    /// MP4 atom or canonical freeform and would otherwise be rejected or split.
    static let canonicalMP4PropertyMapKeys: [MetadataFieldKey: String] = [
        .year: "DATE",
        .contentGroup: "GROUPING",
        .movement: "MOVEMENTNAME",
        .itunesGapless: "GAPLESSPLAYBACK",
        .itunesOwner: "OWNER",
        .showMovement: "SHOWWORKMOVEMENT",
        .tvShowSort: "SHOWSORT",
        .mediaType: "MEDIA",
    ]

    static func canonicalMP4PropertyMapKey(for field: MetadataFieldKey) -> String? {
        canonicalMP4PropertyMapKeys[field]
    }

    /// Known native MP4 fields owned by `MetadataSnapshot.editableMP4Fields`.
    /// Kept alongside live target metadata so even targets without a loaded
    /// snapshot never batch-fill legacy text duplicates of native MP4 atoms.
    static let mp4NativeEditorFieldKeys: Set<MetadataFieldKey> = [
        .itunesAlbumID, .itunesArtistID, .itunesCatalogID, .itunesGenreID,
        .itunesMediaType, .itunesPurchaseDate, .itunesAccount, .itunesComposerID,
        .itunesCountryID, .itunesHDVideo, .storeDescription, .explicitContent,
        .director, .publisher, .conductor,
    ]

    /// Registry PropertyMap keys whose upstream TagLib 2.3.1 MP4 raw write
    /// destination differs from the package's canonical MP4 `writeTarget`
    /// (for example, `MUSICBRAINZ_ARTISTTYPE` writes `F(MUSICBRAINZ_ARTISTTYPE)`
    /// rather than `F(MusicBrainz Artist Type)`). Batch-filling these keys
    /// across MP4 files would create competing atoms alongside typed values.
    static let mp4RawDestinationMismatchKeys: Set<String> = [
        "ACOUSTID_ID",
        "ACOUSTID_FINGERPRINT",
        "MUSICIP_PUID",
        "ITUNNORM",
        "ITUNSMPB",
        "MUSICBRAINZ_ARTISTTYPE",
    ]

    /// Returns true when a plain MP4 raw PropertyMap key actually writes to the
    /// field's canonical MP4 destination atom (native atom or canonical freeform)
    /// rather than a legacy duplicate, mismatched spelling, read-only field, or
    /// custom key.
    static func canBatchFillMP4RawKey(
        _ key: String,
        nativeEditorFields: Set<MetadataFieldKey>
    ) -> Bool {
        guard !key.contains("\0"), !mp4RawDestinationMismatchKeys.contains(key) else {
            return false
        }
        if key == "PODCAST" { return true }
        guard let schema = MetadataFieldRegistry.schema(forPropertyMapKey: key) else {
            return false
        }
        let field = schema.key
        guard !nativeEditorFields.union(mp4NativeEditorFieldKeys).contains(field),
              !schema.isRoleQualified,
              !schema.isArtworkField else {
            return false
        }
        switch field {
        case .custom, .grouping, .standaloneDate, .trackTotal, .discTotal, .rate:
            return false
        default:
            break
        }
        guard schema.writeTarget(for: MetadataNativeFamily.mp4) != nil else { return false }
        let capability = schema.capability(for: MetadataNativeFamily.mp4)
        guard capability == .native || capability == .conventionalExtension else {
            return false
        }
        let canonicalKey = canonicalMP4PropertyMapKey(for: field)
            ?? schema.propertyMapKeys.first.map(MetadataFieldRegistry.normalizePropertyMapKey)
        return canonicalKey == key
    }

    /// Semantic field identity for competing-key detection during batch fills.
    /// Returns nil for custom/unknown keys or storage-backed MP4 rows.
    static func semanticFieldForRawBatchCollisionCheck(_ key: String) -> MetadataFieldKey? {
        guard !key.contains("\0") else { return nil }
        guard let field = MetadataFieldRegistry.schema(forPropertyMapKey: key)?.key,
              field != .custom else {
            return nil
        }
        return field
    }

    /// Single source of truth for MP4 editor write routing and validation,
    /// shared by pre-Done staging checks and the Done commit planner.
    static func planMP4Write(
        original: RawMetadataValueMap,
        submitted: RawMetadataValueMap,
        mp4EditorFieldKeys: [String: MetadataFieldKey],
        reviewedMP4Atoms: [StructuredMP4Atom]?,
        requiresInspectorForPair: (String) -> Bool
    ) -> MP4WritePlanResult {
        let changedValues = submitted.filter { original[$0.key] != $0.value }
        let removingKeys = Set(original.keys).subtracting(submitted.keys)
        let allChangedKeys = Set(changedValues.keys).union(removingKeys)
        guard !allChangedKeys.isEmpty else { return .unchanged }

        var nativeFields: [MetadataFieldKey: MetadataPatchValue] = [:]
        var nativeFieldDraftKeys: [MetadataFieldKey: String] = [:]
        var storageChanges: [MP4StorageKey: [String]?] = [:]
        var rawValuesToSet: [String: [String]] = [:]
        var rawRemovingKeys: Set<String> = []

        for key in allChangedKeys.sorted() {
            let afterValues = changedValues[key]
            if key.contains("\0") {
                if let storage = MP4StorageKey(draftKey: key) {
                    storageChanges[storage] = afterValues
                } else if let field = mp4EditorFieldKeys[key] {
                    switch strictSemanticPatchValue(for: field, values: afterValues) {
                    case .success(let patchValue):
                        nativeFields[field] = patchValue
                        nativeFieldDraftKeys[field] = key
                    case .failure(let rejection):
                        return .rejected(rejection)
                    }
                } else {
                    return .rejected(.invalidDraftKey)
                }
            } else {
                if let afterValues {
                    rawValuesToSet[key] = afterValues
                } else {
                    rawRemovingKeys.insert(key)
                }
            }
        }

        if storageChanges.isEmpty {
            let raw = RawMetadataPatch(valuesToSet: rawValuesToSet, removingKeys: rawRemovingKeys)
            return nativeFields.isEmpty
                ? .raw(raw)
                : .mp4Editor(native: nativeFields, raw: raw)
        }

        // Check mixed-case freeforms against both original and submitted family atoms.
        for storage in storageChanges.keys where storage.isMixedCaseFreeform {
            if isBlockedMixedCaseMP4Freeform(storage, in: original)
                || isBlockedMixedCaseMP4Freeform(storage, in: submitted) {
                return .rejected(.mixedCaseCollidingFreeformUnavailable(atomKey: storage.atomKey))
            }
        }

        let needsSemanticRoute = mp4StorageChangesRequireSemanticWrite(
            storageChanges,
            original: original,
            submitted: submitted
        )

        if !needsSemanticRoute {
            for (storage, afterValues) in storageChanges {
                let rawKey = storage.collidingPropertyMapKey
                if let afterValues {
                    rawValuesToSet[rawKey] = afterValues
                } else {
                    rawRemovingKeys.insert(rawKey)
                }
            }
            let raw = RawMetadataPatch(valuesToSet: rawValuesToSet, removingKeys: rawRemovingKeys)
            return nativeFields.isEmpty
                ? .raw(raw)
                : .mp4Editor(native: nativeFields, raw: raw)
        }

        // Workaround for TagLibAudioMetadata 0.8.4: upstream TagLib's MP4
        // PropertyMap conflates ©grp with F(GROUPING) and ©day with F(DATE),
        // and applyMP4MetadataEditorPatch only accepts the 15 editableMP4Fields.
        // Route colliding edits through version-guarded applyMetadataPatch so
        // native atoms and sibling iTunes freeforms stay strictly independent.
        var semanticFields: [MetadataFieldKey: MetadataPatchValue] = [:]
        var incompatibleKeys: [String] = []
        for field in nativeFields.keys.sorted(by: { $0.rawValue < $1.rawValue }) {
            let draftKey = nativeFieldDraftKeys[field] ?? field.rawValue
            if canSafelyPromoteMP4FieldToSemanticWrite(
                field,
                rawKey: nil,
                reviewedMP4Atoms: reviewedMP4Atoms
            ) {
                semanticFields[field] = nativeFields[field]
            } else {
                incompatibleKeys.append(draftKey)
            }
        }
        guard let reviewedMP4Atoms else {
            return .rejected(.invalidDraftKey)
        }
        for storage in storageChanges.keys.sorted(by: { $0.atomKey < $1.atomKey }) {
            let afterValues = storageChanges[storage] ?? nil
            if storage.isMixedCaseFreeform {
                return .rejected(.mixedCaseCollidingFreeformUnavailable(atomKey: storage.atomKey))
            }
            // TagLibAudioMetadata 0.8.5 verifies semantic Grouping removal
            // against the display value, which falls back to a retained
            // mixed-case freeform after the canonical atom is removed.
            if storage == .canonicalGrouping, afterValues == nil,
               submitted.contains(where: { key, values in
                   guard let sibling = MP4StorageKey(draftKey: key),
                         sibling.field == .grouping, sibling.isMixedCaseFreeform else { return false }
                   return values.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
               }) {
                return .rejected(.mixedCaseCollidingFreeformUnavailable(atomKey: storage.atomKey))
            }
            if let conflictingAtom = conflictingFreeformAtomForSemanticStorageWrite(
                storage,
                reviewedMP4Atoms: reviewedMP4Atoms
            ) {
                return .rejected(.semanticWriteWouldModifyExistingAtom(field: storage.field, atomKey: conflictingAtom))
            }
            switch strictSemanticPatchValue(for: storage.field, values: afterValues) {
            case .success(let patchValue):
                semanticFields[storage.field] = patchValue
            case .failure(let rejection):
                return .rejected(rejection)
            }
        }

        let nativeEditorFieldSet = Set(mp4EditorFieldKeys.values)
        for rawKey in Set(rawValuesToSet.keys).union(rawRemovingKeys).sorted() {
            let rawValues = rawValuesToSet[rawKey]
            switch losslessMP4SemanticPatchEntries(
                rawKey: rawKey,
                values: rawValues,
                nativeEditorFields: nativeEditorFieldSet,
                reviewedMP4Atoms: reviewedMP4Atoms,
                requiresInspectorForPair: requiresInspectorForPair
            ) {
            case .converted(let entries):
                var hasConflict = false
                for (field, _) in entries where semanticFields[field] != nil {
                    hasConflict = true
                }
                if hasConflict {
                    incompatibleKeys.append(rawKey)
                } else {
                    for (field, value) in entries {
                        semanticFields[field] = value
                    }
                }
            case .whitespaceNotPreserved(let field):
                return .rejected(.semanticWriteCannotPreserveWhitespace(field))
            case .unsupported:
                incompatibleKeys.append(rawKey)
            }
        }

        guard incompatibleKeys.isEmpty else {
            return .rejected(.cannotCombineCollidingFieldWithRawEdit(incompatibleKeys: incompatibleKeys))
        }
        return .mp4SemanticFields(semanticFields)
    }

    private static func mp4StorageChangesRequireSemanticWrite(
        _ changes: [MP4StorageKey: [String]?],
        original: RawMetadataValueMap,
        submitted: RawMetadataValueMap
    ) -> Bool {
        for familyKey in ["GROUPING", "DATE"] {
            let nativeKey: MP4StorageKey = familyKey == "GROUPING" ? .contentGroup : .year
            let changedInFamily = changes.keys.filter { $0.collidingPropertyMapKey == familyKey }
            guard !changedInFamily.isEmpty else { continue }
            if changedInFamily.count > 1 { return true }

            let originalFreeforms = original.keys.compactMap(MP4StorageKey.init(draftKey:)).filter {
                $0.collidingPropertyMapKey == familyKey && !$0.isNativeAtom
            }
            let nativeBefore = original[nativeKey.draftKey] != nil

            let changed = changedInFamily[0]
            if changed.isNativeAtom {
                let nativeAfter = submitted[nativeKey.draftKey]
                // TagLib rejects PropertyMap writes when multiple freeform spellings
                // exist, overwrites a sole freeform when adding a native atom, and
                // fails verification when removing a native atom while a freeform exists.
                if originalFreeforms.count > 1 { return true }
                if !originalFreeforms.isEmpty && !(nativeBefore && nativeAfter != nil) {
                    return true
                }
            } else {
                // Freeform-only edit/delete can use PropertyMap only when the
                // native atom is absent, this exact freeform is the sole freeform
                // in the family, and it already existed on disk.
                let existedBefore = original[changed.draftKey] != nil
                if nativeBefore || !existedBefore || originalFreeforms.count > 1 {
                    return true
                }
            }
        }
        return false
    }

    private enum SemanticConversionResult {
        case converted([(MetadataFieldKey, MetadataPatchValue)])
        case whitespaceNotPreserved(MetadataFieldKey)
        case unsupported
    }

    /// Checks whether routing a storage-backed MP4 field (`©grp`, `©day`, or
    /// canonical uppercase `F(GROUPING)`/`F(DATE)`) through `TagLibAudioMetadata`
    /// 0.8.4's semantic `applyMetadataPatch` could delete or alter an untouched
    /// legacy freeform alias in the reviewed file (for example,
    /// `----:com.apple.iTunes:CONTENTGROUP` when writing `©grp` alongside
    /// `----:com.apple.iTunes:GROUPING`).
    private static func conflictingFreeformAtomForSemanticStorageWrite(
        _ storage: MP4StorageKey,
        reviewedMP4Atoms: [StructuredMP4Atom]
    ) -> String? {
        guard let schema = MetadataFieldRegistry.schema(for: storage.field),
              let writeTarget = schema.writeTarget(for: MetadataNativeFamily.mp4) else {
            return storage.atomKey
        }

        var candidateDescriptions = Set(schema.propertyMapKeys.map { $0.uppercased() })
        for mapping in schema.mappings where mapping.format == .mp4 && mapping.storageKind == .mp4Freeform {
            for mappedKey in mapping.keys {
                let stripped = mappedKey.hasPrefix(MP4StorageKey.iTunesFreeformPrefix)
                    ? String(mappedKey.dropFirst(MP4StorageKey.iTunesFreeformPrefix.count))
                    : mappedKey
                candidateDescriptions.insert(stripped.uppercased())
            }
        }
        // Exclude the colliding PropertyMap family sibling (`GROUPING` for `©grp`,
        // `DATE` for `©day`, and sibling case variants already tracked as separate
        // MP4StorageKey rows).
        candidateDescriptions.remove(storage.collidingPropertyMapKey)

        let prefix = MP4StorageKey.iTunesFreeformPrefix
        let lowercasePrefix = prefix.lowercased()
        let matchingFreeforms = reviewedMP4Atoms.filter { atom in
            guard !atom.remove else { return false }
            let description: String
            if atom.key.lowercased().hasPrefix(lowercasePrefix) {
                description = String(atom.key.dropFirst(prefix.count))
            } else if let freeformDescription = atom.freeformDescription {
                description = freeformDescription
            } else {
                return false
            }
            return candidateDescriptions.contains(description.uppercased())
        }

        if writeTarget.storage == .mp4Freeform {
            let expectedAtomKey = MP4StorageKey.iTunesFreeformPrefix + writeTarget.nativeIdentity
            return matchingFreeforms.first(where: { $0.key != expectedAtomKey })?.key
        }
        return matchingFreeforms.first?.key
    }

    /// Verifies that promoting `field` into `applyMetadataPatch` will target the
    /// exact same MP4 atom as the standalone raw/editor route without deleting,
    /// migrating, or duplicating any untouched iTunes freeform atom in the
    /// reviewed file.
    private static func canSafelyPromoteMP4FieldToSemanticWrite(
        _ field: MetadataFieldKey,
        rawKey: String?,
        reviewedMP4Atoms: [StructuredMP4Atom]?
    ) -> Bool {
        guard let reviewedMP4Atoms,
              let schema = MetadataFieldRegistry.schema(for: field),
              let writeTarget = schema.writeTarget(for: MetadataNativeFamily.mp4) else {
            return false
        }

        var candidateDescriptions = Set(schema.propertyMapKeys.map { $0.uppercased() })
        if let rawKey {
            candidateDescriptions.insert(rawKey.uppercased())
        }
        if let canonicalKey = canonicalMP4PropertyMapKey(for: field) {
            candidateDescriptions.insert(canonicalKey.uppercased())
        }
        if writeTarget.storage == .mp4Freeform {
            candidateDescriptions.insert(writeTarget.nativeIdentity.uppercased())
        }
        for mapping in schema.mappings where mapping.format == .mp4 && mapping.storageKind == .mp4Freeform {
            for mappedKey in mapping.keys {
                let stripped = mappedKey.hasPrefix(MP4StorageKey.iTunesFreeformPrefix)
                    ? String(mappedKey.dropFirst(MP4StorageKey.iTunesFreeformPrefix.count))
                    : mappedKey
                candidateDescriptions.insert(stripped.uppercased())
            }
        }

        let prefix = MP4StorageKey.iTunesFreeformPrefix
        let lowercasePrefix = prefix.lowercased()
        let matchingFreeforms = reviewedMP4Atoms.filter { atom in
            guard !atom.remove else { return false }
            let description: String
            if atom.key.lowercased().hasPrefix(lowercasePrefix) {
                description = String(atom.key.dropFirst(prefix.count))
            } else if let freeformDescription = atom.freeformDescription {
                description = freeformDescription
            } else {
                return false
            }
            return candidateDescriptions.contains(description.uppercased())
        }

        if writeTarget.storage == .mp4Freeform {
            let expectedAtomKey = MP4StorageKey.iTunesFreeformPrefix + writeTarget.nativeIdentity
            // Every existing freeform for this field must match the exact
            // case-sensitive target atom key; mixed-case or alternate spellings
            // would either duplicate on edit or fail verification on remove.
            return matchingFreeforms.allSatisfy { $0.key == expectedAtomKey }
        }
        // Native 4-char MP4 atoms: semantic applyMetadataPatch cleans up/migrates
        // freeform aliases (e.g. F(TITLE) alongside ©nam, or F(LABEL) alongside
        // ©pub). Promote only when no freeform alias exists for this field.
        return matchingFreeforms.isEmpty
    }

    /// Converts standard canonical MP4 raw PropertyMap edits (including paired
    /// `TRACKNUMBER`/`DISCNUMBER` and verified canonical writable fields) into
    /// semantic `MetadataPatch` entries when a colliding `Year`/`Date` or
    /// `Content Group`/`Grouping` edit requires `applyMetadataPatch`.
    private static func losslessMP4SemanticPatchEntries(
        rawKey: String,
        values: [String]?,
        nativeEditorFields: Set<MetadataFieldKey>,
        reviewedMP4Atoms: [StructuredMP4Atom]?,
        requiresInspectorForPair: (String) -> Bool
    ) -> SemanticConversionResult {
        if rawKey == "TRACKNUMBER" || rawKey == "DISCNUMBER" {
            guard !requiresInspectorForPair(rawKey) else { return .unsupported }
            let numberField: MetadataFieldKey = rawKey == "TRACKNUMBER" ? .track : .disc
            let totalField: MetadataFieldKey = rawKey == "TRACKNUMBER" ? .trackTotal : .discTotal
            guard canSafelyPromoteMP4FieldToSemanticWrite(numberField, rawKey: rawKey, reviewedMP4Atoms: reviewedMP4Atoms),
                  canSafelyPromoteMP4FieldToSemanticWrite(totalField, rawKey: nil, reviewedMP4Atoms: reviewedMP4Atoms) else {
                return .unsupported
            }
            guard let values else {
                return .converted([(numberField, .remove), (totalField, .remove)])
            }
            guard values.count == 1, let text = values.first else { return .unsupported }
            let components = AudioTagNumberText.components(from: text)
            let numberText = components.number.isEmpty && components.total != nil ? "0" : components.number
            guard let number = Int(numberText), (0...MP4RawRule.rawNumberPairMaximum).contains(number) else {
                return .unsupported
            }
            let total: Int
            if let totalText = components.total {
                guard let parsedTotal = Int(totalText), (0...MP4RawRule.rawNumberPairMaximum).contains(parsedTotal) else {
                    return .unsupported
                }
                total = parsedTotal
            } else {
                total = 0
            }
            // Semantic patch encodes 0 as removal; a 0/0 raw sentinel cannot be
            // distinguished from full removal through applyMetadataPatch.
            guard number > 0 || total > 0 else { return .unsupported }
            return .converted([
                (numberField, number > 0 ? .integer(number) : .remove),
                (totalField, total > 0 ? .integer(total) : .remove),
            ])
        }

        // Only keys whose raw MP4 PropertyMap destination matches the package's
        // canonical MP4 semantic writeTarget AND whose reviewed file has no
        // conflicting/mixed-case freeform atom may be converted losslessly.
        guard rawKey != "PODCAST",
              canBatchFillMP4RawKey(rawKey, nativeEditorFields: nativeEditorFields),
              let field = MetadataFieldRegistry.schema(forPropertyMapKey: rawKey)?.key,
              canSafelyPromoteMP4FieldToSemanticWrite(field, rawKey: rawKey, reviewedMP4Atoms: reviewedMP4Atoms) else {
            return .unsupported
        }
        switch strictSemanticPatchValue(for: field, values: values) {
        case .success(let patchValue):
            return .converted([(field, patchValue)])
        case .failure(.semanticWriteCannotPreserveWhitespace(let field)):
            return .whitespaceNotPreserved(field)
        case .failure:
            return .unsupported
        }
    }

    private enum PatchValueResult {
        case success(MetadataPatchValue)
        case failure(MP4WriteRejection)
    }

    /// Strict semantic patch conversion used by MP4 editor write paths
    /// (`applyMetadataPatch` and `applyMP4MetadataEditorPatch`). Because
    /// TagLibAudioMetadata 0.8.4 trims leading/trailing whitespace on `.text`
    /// and `.values` patches, any untrimmed text value is rejected explicitly
    /// instead of silently losing spaces on disk.
    private static func strictSemanticPatchValue(
        for field: MetadataFieldKey,
        values: [String]?
    ) -> PatchValueResult {
        guard let values else { return .success(.remove) }
        guard let kinds = MetadataFieldRegistry.schema(for: field)?.acceptedPatchValueKinds else {
            return .failure(.invalidSemanticValue(field))
        }
        let isTextField = kinds.contains(.text) || kinds.contains(.values)
        if isTextField {
            if values.contains(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0 != $0.trimmingCharacters(in: .whitespacesAndNewlines) }) {
                return .failure(.semanticWriteCannotPreserveWhitespace(field))
            }
        }
        guard let patchValue = patchValue(for: field, values: values) else {
            return .failure(.invalidSemanticValue(field))
        }
        if case .integer(let value) = patchValue,
           let maximum = mp4IntegerMaximum(for: field),
           !(0...maximum).contains(value) {
            return .failure(.invalidSemanticValue(field))
        }
        return .success(patchValue)
    }

    static func mp4IntegerMaximum(for field: MetadataFieldKey) -> Int? {
        switch field {
        case .bpm, .movementNumber, .movementCount:
            return Int(Int16.max)
        case .itunesArtistID, .itunesGenreID, .itunesComposerID, .itunesCountryID, .tvEpisode, .tvSeason:
            return Int(Int32.max)
        default:
            return nil
        }
    }

    enum MP4RawRule: Equatable {
        /// Workaround for TagLibAudioMetadata 0.8.4 `applyRawMetadataPatch` /
        /// upstream TagLib 2.3.1 MP4 PropertyMap projection: raw PropertyMap
        /// writes for `trkn`/`disk` fail verification above Int16.max (32,767),
        /// whereas semantic `applyMetadataPatch` supports up to UInt16.max
        /// (65,535).
        static let rawNumberPairMaximum = Int(Int16.max)

        case numberPair
        case integer(maximum: Int)
        case legacyNumbering(MetadataFieldKey)

        func replacement(_ values: [String], before: [String]?) -> [String]? {
            guard values.count == 1, let value = values.first else { return nil }
            switch self {
            case .legacyNumbering:
                return nil
            case .integer(let maximum):
                let text = value.trimmingCharacters(in: .whitespacesAndNewlines)
                guard let number = Int(text), (0...maximum).contains(number) else { return nil }
                return [String(number)]
            case .numberPair:
                let components = AudioTagNumberText.components(from: value)
                let bounds = 0...Self.rawNumberPairMaximum
                let numberText = components.number.isEmpty && components.total != nil ? "0" : components.number
                guard let number = Int(numberText), bounds.contains(number) else { return nil }
                let previousTotal = before?.first.flatMap { AudioTagNumberText.components(from: $0).total }
                guard let totalText = components.total ?? previousTotal else { return [String(number)] }
                guard let total = Int(totalText), bounds.contains(total) else { return nil }
                // TagLib omits an absent total from the PropertyMap readback.
                return [total == 0 ? String(number) : "\(number)/\(total)"]
            }
        }
    }

    // The upstream PropertyMap uses a single typed MP4 atom for these keys.
    // The package still owns the actual encoding and write verification.
    static func mp4RawRule(for key: String) -> MP4RawRule? {
        switch key {
        case "TRACKNUMBER", "DISCNUMBER": return .numberPair
        case "BPM", "MOVEMENTNUMBER", "MOVEMENTCOUNT": return .integer(maximum: Int(Int16.max))
        case "TVEPISODE", "TVSEASON": return .integer(maximum: Int(Int32.max))
        case "COMPILATION", "GAPLESSPLAYBACK", "PODCAST", "SHOWWORKMOVEMENT": return .integer(maximum: 1)
        default: return legacyMP4NumberField(for: key).map(MP4RawRule.legacyNumbering)
        }
    }

    /// Recognized identities in the package's numbering compatibility contract.
    /// The editor delegates repair of a pair with these records to the Inspector.
    static func legacyMP4NumberField(for key: String) -> MetadataFieldKey? {
        switch key {
        case "AUDIOMATOR_TRACKNUMBER_TEXT", "TAGLIBAUDIOMETADATA_TRACKNUMBER_TEXT": return .track
        case "AUDIOMATOR_DISCNUMBER_TEXT", "TAGLIBAUDIOMETADATA_DISCNUMBER_TEXT": return .disc
        default:
            let field = MetadataFieldRegistry.schema(forPropertyMapKey: key)?.key
            switch field {
            case .track, .trackTotal, .disc, .discTotal: return field
            default: return nil
            }
        }
    }

    static func values(for field: MP4MetadataEditorField) -> [String]? {
        guard let atom = field.atom else { return nil }
        return atom.type == "stringList" ? atom.values : [atom.value]
    }

    static func patchValue(for field: MetadataFieldKey, values: [String]?) -> MetadataPatchValue? {
        guard let values else { return .remove }
        let trimmed = values.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard let first = trimmed.first, trimmed.allSatisfy({ !$0.isEmpty }) else { return nil }
        if field == .explicitContent {
            guard trimmed.count == 1, let code = Int(first), (0...2).contains(code) else { return nil }
            return .integer(code)
        }
        guard let kinds = MetadataFieldRegistry.schema(for: field)?.acceptedPatchValueKinds else { return nil }
        if kinds.contains(.values), trimmed.count > 1 || !kinds.contains(.text) {
            return .values(trimmed)
        }
        guard trimmed.count == 1 else { return nil }
        return ContainerFieldValue.parse(first, acceptedKinds: kinds)?.patchValue
    }
}
