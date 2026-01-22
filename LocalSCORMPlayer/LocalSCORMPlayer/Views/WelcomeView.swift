import SwiftUI
import UniformTypeIdentifiers

/// Welcome screen with drag-drop zone for loading SCORM packages
public struct WelcomeView: View {
    @Binding var loadedPackage: SCORMPackage?
    @State private var isDragOver = false
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showError = false

    private let packageLoader = PackageLoader()

    public init(loadedPackage: Binding<SCORMPackage?>) {
        self._loadedPackage = loadedPackage
    }

    public var body: some View {
        VStack(spacing: 24) {
            Spacer()

            // App icon placeholder
            Image(systemName: "doc.zipper")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)

            Text("Local SCORM Player")
                .font(.largeTitle)
                .fontWeight(.semibold)

            Text("Drop a SCORM package here to begin")
                .font(.title3)
                .foregroundStyle(.secondary)

            // Drop zone
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        isDragOver ? Color.accentColor : Color.secondary.opacity(0.3),
                        style: StrokeStyle(lineWidth: 2, dash: [8])
                    )
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(isDragOver ? Color.accentColor.opacity(0.1) : Color.clear)
                    )

                VStack(spacing: 12) {
                    if isLoading {
                        ProgressView()
                            .progressViewStyle(.circular)
                        Text("Loading package...")
                            .foregroundStyle(.secondary)
                    } else {
                        Image(systemName: "arrow.down.doc")
                            .font(.system(size: 32))
                            .foregroundStyle(.secondary)
                        Text("Drop .zip file")
                            .foregroundStyle(.secondary)

                        Button("Or browse...") {
                            openFilePicker()
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
            .frame(width: 300, height: 180)
            .onDrop(of: [.fileURL], isTargeted: $isDragOver) { providers in
                handleDrop(providers: providers)
                return true
            }

            Spacer()

            // Version info
            Text("Supports SCORM 1.2 and SCORM 2004")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(32)
        .frame(minWidth: 400, minHeight: 400)
        .alert("Error Loading Package", isPresented: $showError) {
            Button("OK") { }
        } message: {
            Text(errorMessage ?? "Unknown error")
        }
    }

    private func openFilePicker() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType.zip]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.message = "Select a SCORM package (.zip)"

        if panel.runModal() == .OK, let url = panel.url {
            loadPackage(from: url)
        }
    }

    private func handleDrop(providers: [NSItemProvider]) {
        guard let provider = providers.first else { return }

        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, error in
            guard let data = item as? Data,
                  let url = URL(dataRepresentation: data, relativeTo: nil) else {
                DispatchQueue.main.async {
                    errorMessage = "Could not read dropped file"
                    showError = true
                }
                return
            }

            DispatchQueue.main.async {
                loadPackage(from: url)
            }
        }
    }

    private func loadPackage(from url: URL) {
        isLoading = true
        errorMessage = nil

        Task {
            do {
                let package = try await packageLoader.loadPackage(from: url)
                await MainActor.run {
                    loadedPackage = package
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                    isLoading = false
                }
            }
        }
    }
}
