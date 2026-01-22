import SwiftUI
import LocalSCORMPlayerCore

/// Main content view with navigation split view layout
struct ContentView: View {
    @State private var loadedPackage: SCORMPackage?
    @State private var apiBridge: SCORMAPIBridge?
    @State private var showInspector = true

    private let packageLoader = PackageLoader()

    var body: some View {
        Group {
            if let package = loadedPackage, let bridge = apiBridge {
                // Player view with inspector
                HSplitView {
                    PlayerView(package: package, apiBridge: bridge)
                        .frame(minWidth: 400)

                    if showInspector {
                        InspectorView(apiBridge: bridge)
                            .frame(minWidth: 280, maxWidth: 400)
                    }
                }
            } else {
                // Welcome view
                WelcomeView(loadedPackage: $loadedPackage)
            }
        }
        .onChange(of: loadedPackage) { newValue in
            if let package = newValue {
                apiBridge = SCORMAPIBridge(version: package.version)
            } else {
                apiBridge = nil
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    openPackage()
                } label: {
                    Label("Open Package", systemImage: "doc.zipper")
                }

                if loadedPackage != nil {
                    Divider()

                    Button {
                        closePackage()
                    } label: {
                        Label("Close", systemImage: "xmark")
                    }

                    Button {
                        showInspector.toggle()
                    } label: {
                        Label(
                            showInspector ? "Hide Inspector" : "Show Inspector",
                            systemImage: showInspector ? "sidebar.right" : "sidebar.right"
                        )
                    }
                }
            }
        }
        .onDisappear {
            // Clean up when view disappears
            if let package = loadedPackage {
                packageLoader.cleanup(package: package)
            }
        }
    }

    private func openPackage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.zip]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.message = "Select a SCORM package (.zip)"

        if panel.runModal() == .OK, let url = panel.url {
            loadPackage(from: url)
        }
    }

    private func loadPackage(from url: URL) {
        Task {
            do {
                // Clean up previous package if any
                if let oldPackage = loadedPackage {
                    packageLoader.cleanup(package: oldPackage)
                }

                let package = try await packageLoader.loadPackage(from: url)
                await MainActor.run {
                    loadedPackage = package
                }
            } catch {
                await MainActor.run {
                    // Show error alert
                    let alert = NSAlert()
                    alert.messageText = "Error Loading Package"
                    alert.informativeText = error.localizedDescription
                    alert.alertStyle = .warning
                    alert.addButton(withTitle: "OK")
                    alert.runModal()
                }
            }
        }
    }

    private func closePackage() {
        if let package = loadedPackage {
            packageLoader.cleanup(package: package)
        }
        loadedPackage = nil
        apiBridge = nil
    }
}
