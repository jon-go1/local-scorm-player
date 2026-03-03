import SwiftUI

/// View that contains the SCORM content player
public struct PlayerView: View {
    public let package: SCORMPackage
    @ObservedObject public var apiBridge: SCORMAPIBridge

    public init(package: SCORMPackage, apiBridge: SCORMAPIBridge) {
        self.package = package
        self.apiBridge = apiBridge
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Title bar with package info
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(package.displayName)
                        .font(.headline)
                        .lineLimit(1)

                    Text(package.version.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                // Session status indicator
                SessionStatusView(dataModel: apiBridge.dataModel)

                // Reload button
                Button {
                    apiBridge.reloadPackage()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .help("Reload SCORM package")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(nsColor: .controlBackgroundColor))

            Divider()

            // WebView with SCORM content
            SCORMWebView(package: package, apiBridge: apiBridge)
                .id(apiBridge.reloadCounter)
        }
    }
}

/// Shows the current session status
public struct SessionStatusView: View {
    @ObservedObject public var dataModel: SCORMDataModel

    public init(dataModel: SCORMDataModel) {
        self.dataModel = dataModel
    }

    public var body: some View {
        HStack(spacing: 8) {
            // Initialization status
            Circle()
                .fill(statusColor)
                .frame(width: 8, height: 8)

            Text(statusText)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(4)
    }

    private var statusColor: Color {
        if dataModel.isTerminated {
            return .gray
        } else if dataModel.isInitialized {
            return .green
        } else {
            return .orange
        }
    }

    private var statusText: String {
        if dataModel.isTerminated {
            return "Terminated"
        } else if dataModel.isInitialized {
            return "Active"
        } else {
            return "Not Started"
        }
    }
}
