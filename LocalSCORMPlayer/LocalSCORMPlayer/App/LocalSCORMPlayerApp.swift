import SwiftUI
import AppKit
import LocalSCORMPlayerCore

@main
struct LocalSCORMPlayerApp: App {
    init() {
        // Ensure app appears in dock (SPM executables default to background-only)
        NSApplication.shared.setActivationPolicy(.regular)

        // Set a custom dock icon
        NSApplication.shared.applicationIconImage = createAppIcon()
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

/// Creates a custom app icon for the dock
private func createAppIcon() -> NSImage {
    let size = NSSize(width: 512, height: 512)
    let image = NSImage(size: size)

    image.lockFocus()

    // Draw rounded rectangle background with gradient
    let backgroundRect = NSRect(origin: .zero, size: size)
    let cornerRadius: CGFloat = 100

    let backgroundPath = NSBezierPath(roundedRect: backgroundRect, xRadius: cornerRadius, yRadius: cornerRadius)

    // Gradient from blue to purple (learning/education theme)
    let gradient = NSGradient(colors: [
        NSColor(red: 0.2, green: 0.5, blue: 0.9, alpha: 1.0),
        NSColor(red: 0.5, green: 0.3, blue: 0.8, alpha: 1.0)
    ])
    gradient?.draw(in: backgroundPath, angle: -45)

    // Draw the SF Symbol
    let config = NSImage.SymbolConfiguration(pointSize: 220, weight: .medium)
    if let symbolImage = NSImage(systemSymbolName: "doc.zipper", accessibilityDescription: nil)?
        .withSymbolConfiguration(config) {

        // Draw symbol in white, centered
        let symbolSize = symbolImage.size
        let symbolOrigin = NSPoint(
            x: (size.width - symbolSize.width) / 2,
            y: (size.height - symbolSize.height) / 2
        )

        // Tint the symbol white
        let tintedSymbol = NSImage(size: symbolSize)
        tintedSymbol.lockFocus()
        NSColor.white.set()
        let symbolRect = NSRect(origin: .zero, size: symbolSize)
        symbolImage.draw(in: symbolRect)
        symbolRect.fill(using: .sourceIn)
        tintedSymbol.unlockFocus()

        tintedSymbol.draw(at: symbolOrigin, from: .zero, operation: .sourceOver, fraction: 1.0)
    }

    image.unlockFocus()
    return image
}
