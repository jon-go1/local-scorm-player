import Foundation
import WebKit

/// Handles the scorm:// URL scheme for synchronous JavaScript API calls
final class SCORMURLSchemeHandler: NSObject, WKURLSchemeHandler {

    /// The API bridge to handle calls
    private let apiBridge: SCORMAPIBridge

    init(apiBridge: SCORMAPIBridge) {
        self.apiBridge = apiBridge
        super.init()
        debugLog("[SCORMURLSchemeHandler] init with apiBridge: \(ObjectIdentifier(apiBridge))")
    }

    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        debugLog("[SCORMURLSchemeHandler] >>> START webView:start called!")

        guard let url = urlSchemeTask.request.url else {
            debugLog("[SCORMURLSchemeHandler] Bad URL in request")
            urlSchemeTask.didFailWithError(URLError(.badURL))
            return
        }

        debugLog("[SCORMURLSchemeHandler] Received request: \(url)")

        // Parse the URL: scorm://api/method/param1/param2/...
        // Note: "api" is the host, method and params are in the path
        let pathComponents = url.pathComponents.filter { $0 != "/" }
        debugLog("[SCORMURLSchemeHandler] host: \(url.host ?? "nil"), pathComponents: \(pathComponents)")

        guard url.host == "api", pathComponents.count >= 1 else {
            debugLog("[SCORMURLSchemeHandler] GUARD FAILED - Invalid URL format")
            sendResponse(urlSchemeTask, body: "")
            return
        }
        debugLog("[SCORMURLSchemeHandler] GUARD PASSED")

        let method = pathComponents[0]
        let parameters = Array(pathComponents.dropFirst(1)).map { param in
            param.removingPercentEncoding ?? param
        }

        // Call the bridge on the main thread
        var result = ""

        print("[SCORMURLSchemeHandler] Thread: \(Thread.current), isMain: \(Thread.isMainThread)")

        debugLog("[SCORMURLSchemeHandler] method: \(method), isMain: \(Thread.isMainThread)")

        // CRITICAL: WKURLSchemeHandler is called on a non-main thread.
        // We need to call the MainActor-isolated bridge on main thread.
        // Using semaphore will deadlock if main thread is busy, so we use RunLoop instead.
        if Thread.isMainThread {
            debugLog("[SCORMURLSchemeHandler] On main thread, calling directly")
            result = apiBridge.handleAPICallSync(method: method, parameters: parameters)
        } else {
            debugLog("[SCORMURLSchemeHandler] On background thread, dispatching to main")
            // Use a run loop spin instead of semaphore to avoid deadlock
            var completed = false
            DispatchQueue.main.async {
                result = self.apiBridge.handleAPICallSync(method: method, parameters: parameters)
                completed = true
            }
            // Spin wait (not ideal but avoids deadlock)
            while !completed {
                RunLoop.current.run(mode: .default, before: Date(timeIntervalSinceNow: 0.001))
            }
            debugLog("[SCORMURLSchemeHandler] Main thread call completed")
        }

        debugLog("[SCORMURLSchemeHandler] Result: \(result), apiBridge.apiCalls.count: \(apiBridge.apiCalls.count)")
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
