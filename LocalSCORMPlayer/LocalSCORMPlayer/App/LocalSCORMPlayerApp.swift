import SwiftUI
import LocalSCORMPlayerCore

@main
struct LocalSCORMPlayerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.automatic)
        .commands {
            // File menu
            CommandGroup(replacing: .newItem) {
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
