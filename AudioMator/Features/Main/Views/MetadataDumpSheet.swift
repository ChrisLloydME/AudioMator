import SwiftUI

struct MetadataDumpSheet: View {
    let metadataDumpText: String
    let onClose: () -> Void

    private var displayText: String {
        metadataDumpText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "(No metadata details)"
            : metadataDumpText
    }

    var body: some View {
        ScrollView {
            Text(verbatim: displayText)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 24)
        }
        .audiomatorSafeAreaBar(edge: .top, spacing: 0) {
            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Metadata Details")
                        .font(.title3.weight(.semibold))

                    Text("Review raw tags and file properties for the selected files.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button("Copy") {
                    MacPasteboard.copy(metadataDumpText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .audiomatorSafeAreaBar(edge: .bottom, spacing: 0) {
            HStack {
                Spacer()

                Button("Done") {
                    onClose()
                }
                .keyboardShortcut(.defaultAction)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
        .audiomatorScrollEdgeEffect(.soft, for: .vertical)
        .frame(width: 760, height: 560)
    }
}
