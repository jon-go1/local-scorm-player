import SwiftUI
import WebKit

/// SwiftUI wrapper for WKWebView that loads SCORM content
public struct SCORMWebView: NSViewRepresentable {
    public let package: SCORMPackage
    public let apiBridge: SCORMAPIBridge

    public init(package: SCORMPackage, apiBridge: SCORMAPIBridge) {
        self.package = package
        self.apiBridge = apiBridge
    }

    public func makeNSView(context: Context) -> WKWebView {
        debugLog("[SCORMWebView] makeNSView with apiBridge: \(ObjectIdentifier(apiBridge))")

        // Create configuration with custom URL scheme handler
        let config = WKWebViewConfiguration()

        // Register the scorm:// scheme handler
        let schemeHandler = SCORMURLSchemeHandler(apiBridge: apiBridge)
        config.setURLSchemeHandler(schemeHandler, forURLScheme: "scorm")

        // Allow file access for local content
        config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")

        // Inject the SCORM API script
        if let script = loadAPIScript() {
            print("[SCORMWebView] Injecting API script (\(script.count) bytes)")
            let userScript = WKUserScript(
                source: script,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: false
            )
            config.userContentController.addUserScript(userScript)
        } else {
            print("[SCORMWebView] ERROR: No API script to inject!")
        }

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator

        // Enable developer tools in debug builds
        #if DEBUG
        webView.configuration.preferences.setValue(true, forKey: "developerExtrasEnabled")
        #endif

        return webView
    }

    public func updateNSView(_ webView: WKWebView, context: Context) {
        // Load the content if URL has changed
        let launchURL = package.launchURL
        print("[SCORMWebView] updateNSView - launchURL: \(launchURL.path)")
        print("[SCORMWebView] updateNSView - extractedURL: \(package.extractedURL.path)")
        if webView.url != launchURL {
            // Stop any existing media before loading new content
            stopAllMedia(in: webView)
            print("[SCORMWebView] Loading content from: \(launchURL)")
            webView.loadFileURL(launchURL, allowingReadAccessTo: package.extractedURL)
        }
    }

    public static func dismantleNSView(_ webView: WKWebView, coordinator: Coordinator) {
        print("[SCORMWebView] Dismantling WebView - stopping all media")
        // Stop all media playback when view is removed
        stopAllMedia(in: webView)
        // Load blank page to fully stop any background processes
        webView.loadHTMLString("", baseURL: nil)
    }

    private static func stopAllMedia(in webView: WKWebView) {
        // Pause all audio and video elements
        let stopMediaScript = """
            (function() {
                // Stop all video elements
                document.querySelectorAll('video').forEach(function(video) {
                    video.pause();
                    video.src = '';
                    video.load();
                });
                // Stop all audio elements
                document.querySelectorAll('audio').forEach(function(audio) {
                    audio.pause();
                    audio.src = '';
                    audio.load();
                });
                // Stop any Web Audio API contexts
                if (window.AudioContext) {
                    // Can't easily stop all contexts, but clearing sources helps
                }
                console.log('[LocalSCORMPlayer] Media stopped');
            })();
        """
        webView.evaluateJavaScript(stopMediaScript) { _, error in
            if let error = error {
                print("[SCORMWebView] Error stopping media: \(error)")
            }
        }
    }

    private func stopAllMedia(in webView: WKWebView) {
        Self.stopAllMedia(in: webView)
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    private func loadAPIScript() -> String? {
        let scriptName = package.version == .scorm12 ? "scorm-api-12" : "scorm-api-2004"
        print("[SCORMWebView] Loading API script: \(scriptName)")

        // Try to load from bundle resources
        if let url = Bundle.main.url(forResource: scriptName, withExtension: "js"),
           let script = try? String(contentsOf: url) {
            print("[SCORMWebView] Loaded script from Bundle.main")
            return script
        }

        // Fallback: try loading from module bundle (Swift Package)
        if let url = Bundle.module.url(forResource: scriptName, withExtension: "js"),
           let script = try? String(contentsOf: url) {
            print("[SCORMWebView] Loaded script from Bundle.module")
            return script
        }

        print("[SCORMWebView] WARNING: Could not load API script!")
        return nil
    }

    public class Coordinator: NSObject, WKNavigationDelegate {
        public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // Content loaded successfully
        }

        public func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            print("[SCORMWebView] Navigation failed: \(error.localizedDescription)")
        }

        public func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            print("[SCORMWebView] Provisional navigation failed: \(error.localizedDescription)")
        }

        public func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            // Allow all navigation within the SCORM content
            decisionHandler(.allow)
        }
    }
}
