import XCTest
@testable import AudioMator

@MainActor
extension MetadataEditorStore {
    var selectedFieldKey: String? {
        get { selectedRowIDs.first?.key }
        set {
            guard let newValue else {
                selectedRowIDs = []
                return
            }
            let matches = rowIDs(for: [newValue])
            XCTAssertEqual(matches.count, 1, "Select a row by its format-qualified ID when the key is ambiguous.")
            selectedRowIDs = matches
        }
    }

    func rowIDs(for keys: Set<String>) -> Set<MetadataEditorRow.ID> {
        Set(rows.filter { keys.contains($0.key) }.map(\.id))
    }

    func upsertField(key: String, value: String) {
        upsertField(key: key, values: [value])
    }

    func upsertField(key: String, values: [String]) {
        _ = addField(key: key, values: values)
    }

    func setFieldValues(_ values: [String], forKey key: String) {
        selectedFieldKey = key
        guard let context = makeEditFieldContext() else {
            return XCTFail("Metadata Editor row is unavailable")
        }
        _ = commitFieldEntry(context, typedKey: "", values: values)
    }

    func deleteField(named key: String) {
        deleteRows(rowIDs(for: [key]))
    }

    func makeTextUtilityPreview(
        pipeline: TextEditPipeline,
        fieldKeys: Set<String>
    ) -> MetadataTextUtilityPreview? {
        makeTextUtilityPreview(pipeline: pipeline, rowIDs: rowIDs(for: fieldKeys))
    }
}
