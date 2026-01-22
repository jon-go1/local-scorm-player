import Foundation
import WebKit

/// Handles the scorm:// URL scheme for synchronous JavaScript API calls
final class SCORMURLSchemeHandler: NSObject, WKURLSchemeHandler {

    /// The API bridge to handle calls
    private let apiBridge: SCORMAPIBridge

    init(apiBridge: SCORMAPIBridge) {
        self.apiBridge = apiBridge
        super.init()
    }

    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url else {
            urlSchemeTask.didFailWithError(URLError(.badURL))
            return
        }

        // Parse the URL: scorm://api/method/param1/param2/...
        let pathComponents = url.pathComponents.filter { $0 != "/" }

        guard pathComponents.count >= 2,
              pathComponents[0] == "api" else {
            // Invalid URL format
            sendResponse(urlSchemeTask, body: "")
            return
        }

        let method = pathComponents[1]
        let parameters = Array(pathComponents.dropFirst(2)).map { param in
            param.removingPercentEncoding ?? param
        }

        // Call the bridge on the main thread
        // Note: Since WKURLSchemeHandler methods are called on the main thread,
        // and our bridge is MainActor-isolated, we can dispatch synchronously
        var result = ""

        // Use DispatchQueue to ensure we're handling the main actor correctly
        if Thread.isMainThread {
            result = MainActor.assumeIsolated {
                apiBridge.handleAPICall(method: method, parameters: parameters)
            }
        } else {
            DispatchQueue.main.sync {
                result = MainActor.assumeIsolated {
                    self.apiBridge.handleAPICall(method: method, parameters: parameters)
                }
            }
        }

        sendResponse(urlSchemeTask, body: result)
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {
        // Nothing to clean up for synchronous requests
    }

    private func sendResponse(_ task: WKURLSchemeTask, body: String) {
        let data = body.data(using: .utf8) ?? Data()

        let response = URLResponse(
            url: task.request.url ?? URL(string: "scorm://")!,
            mimeType: "text/plain",
            expectedContentLength: data.count,
            textEncodingName: "utf-8"
        )

        task.didReceive(response)
        task.didReceive(data)
        task.didFinish()
    }
}
