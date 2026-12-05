import SwiftUI

let audioMatorSupportEmail = "AudioMator@lloydME.com"

struct AppIdentityView<Details: View>: View {
    @ViewBuilder var details: Details

    var body: some View {
        HStack(alignment: .center, spacing: 34) {
            if let applicationIcon = MacApplication.appIconImage {
                Image(nsImage: applicationIcon)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 164, height: 164)
                    .shadow(color: .black.opacity(0.18), radius: 18, y: 8)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(appDisplayName)
                        .font(.system(size: 52, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)

                    HStack(spacing: 14) {
                        Text("Version \(shortVersionString)")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.secondary)

                        Text("Build \(buildNumber)")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }

                details
            }
        }
    }

    private var appDisplayName: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
            ?? (Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String)
            ?? "AudioMator"
    }

    private var shortVersionString: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "Unknown"
    }

    private var buildNumber: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String) ?? "Unknown"
    }
}
