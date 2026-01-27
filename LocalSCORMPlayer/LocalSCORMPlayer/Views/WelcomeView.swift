import SwiftUI
import UniformTypeIdentifiers

/// Welcome screen with drag-drop zone for loading SCORM packages
public struct WelcomeView: View {
    @Binding var loadedPackage: SCORMPackage?
    @Binding var apiBridge: SCORMAPIBridge?
    @State private var isDragOver = false
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showError = false

    private let packageLoader = PackageLoader()

    public init(loadedPackage: Binding<SCORMPackage?>, apiBridge: Binding<SCORMAPIBridge?>) {
        self._loadedPackage = loadedPackage
        self._apiBridge = apiBridge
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
        print("[WelcomeView] Opening file picker")
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType.zip]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.message = "Select a SCORM package (.zip)"

        let result = panel.runModal()
        print("[WelcomeView] File picker result: \(result)")
        if result == .OK, let url = panel.url {
            print("[WelcomeView] Selected file: \(url.path)")
            loadPackage(from: url)
        }
    }

    private func handleDrop(providers: [NSItemProvider]) {
        print("[WelcomeView] handleDrop called with \(providers.count) providers")
        guard let provider = providers.first else {
            print("[WelcomeView] No provider found")
            return
        }

        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, error in
            print("[WelcomeView] loadItem callback - item: \(String(describing: item)), error: \(String(describing: error))")
            guard let data = item as? Data,
                  let url = URL(dataRepresentation: data, relativeTo: nil) else {
                print("[WelcomeView] Failed to get URL from dropped item")
                DispatchQueue.main.async {
                    errorMessage = "Could not read dropped file"
                    showError = true
                }
                return
            }

            print("[WelcomeView] Dropped file URL: \(url.path)")
            DispatchQueue.main.async {
                loadPackage(from: url)
            }
        }
    }

    private func loadPackage(from url: URL) {
        print("[WelcomeView] Loading package from: \(url.path)")
        isLoading = true
        errorMessage = nil

        Task {
            do {
                print("[WelcomeView] Starting package load...")
                let package = try await packageLoader.loadPackage(from: url)
                print("[WelcomeView] Package loaded successfully: \(package.title)")
                await MainActor.run {
                    // Create apiBridge BEFORE setting package to ensure they're set together
                    let bridge = SCORMAPIBridge(version: package.version)
                    apiBridge = bridge
                    loadedPackage = package
                    isLoading = false
                }
            } catch {
                print("[WelcomeView] Error loading package: \(error)")
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                    isLoading = false
                }
            }
        }
    }
}
