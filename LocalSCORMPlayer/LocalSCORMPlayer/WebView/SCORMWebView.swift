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
        // Create configuration with custom URL scheme handler
        let config = WKWebViewConfiguration()

        // Register the scorm:// scheme handler
        let schemeHandler = SCORMURLSchemeHandler(apiBridge: apiBridge)
        config.setURLSchemeHandler(schemeHandler, forURLScheme: "scorm")

        // Allow file access for local content
        config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")

        // Inject the SCORM API script
        if let script = loadAPIScript() {
            let userScript = WKUserScript(
                source: script,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: false
            )
            config.userContentController.addUserScript(userScript)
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
        if webView.url != launchURL {
            webView.loadFileURL(launchURL, allowingReadAccessTo: package.extractedURL)
        }
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    private func loadAPIScript() -> String? {
        let scriptName = package.version == .scorm12 ? "scorm-api-12" : "scorm-api-2004"

        // Try to load from bundle resources
        if let url = Bundle.main.url(forResource: scriptName, withExtension: "js"),
           let script = try? String(contentsOf: url) {
            return script
        }

        // Fallback: try loading from module bundle (Swift Package)
        if let url = Bundle.module.url(forResource: scriptName, withExtension: "js"),
           let script = try? String(contentsOf: url) {
            return script
        }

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
