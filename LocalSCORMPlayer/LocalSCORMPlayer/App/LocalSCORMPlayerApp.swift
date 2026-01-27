import SwiftUI
import AppKit
import LocalSCORMPlayerCore

@main
struct LocalSCORMPlayerApp: App {
    init() {
        // Ensure app appears in dock (SPM executables default to background-only)
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.automatic)
        .commands {
            // File menu - add Open Package after the default New Window
            CommandGroup(after: .newItem) {
                Button("Open Package...") {
                    NotificationCenter.default.post(name: .openPackage, object: nil)
                }
                .keyboardShortcut("o", modifiers: .command)
            }

            // View menu
            CommandGroup(after: .toolbar) {
                Button("Toggle Inspector") {
                    NotificationCenter.default.post(name: .toggleInspector, object: nil)
                }
                .keyboardShortcut("i", modifiers: [.command, .option])
            }
        }
    }
}

// Notification names for menu commands
extension Notification.Name {
    static let openPackage = Notification.Name("openPackage")
    static let toggleInspector = Notification.Name("toggleInspector")
}
