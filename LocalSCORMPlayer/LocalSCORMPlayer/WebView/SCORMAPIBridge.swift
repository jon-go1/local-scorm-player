import Foundation
import Combine

/// Bridge between JavaScript API calls and the SCORM data model
@MainActor
public final class SCORMAPIBridge: ObservableObject {
    /// The data model for this session
    @Published public private(set) var dataModel: SCORMDataModel

    /// Log of all API calls
    @Published public private(set) var apiCalls: [APICall] = []

    /// User-edited values that persist across reloads
    @Published public var userOverrides: [String: String] = [:]

    /// Counter to trigger WebView recreation on reload
    @Published public var reloadCounter: Int = 0

    /// Current SCORM version
    public let version: SCORMVersion

    public init(version: SCORMVersion) {
        self.version = version
        self.dataModel = SCORMDataModel(version: version)
    }

    /// Handle an API call synchronously (must be called from main thread)
    /// This is a non-isolated entry point for the URL scheme handler
    public nonisolated func handleAPICallSync(method: String, parameters: [String]) -> String {
        debugLog("[SCORMAPIBridge] handleAPICallSync called: \(method), isMain: \(Thread.isMainThread)")
        // We must be on the main thread for this to work safely
        assert(Thread.isMainThread, "handleAPICallSync must be called from main thread")
        let result = MainActor.assumeIsolated {
            self.handleAPICall(method: method, parameters: parameters)
        }
        debugLog("[SCORMAPIBridge] handleAPICallSync returning: \(result)")
        return result
    }

    /// Handle an API call from JavaScript
    public func handleAPICall(method: String, parameters: [String]) -> String {
        print("[SCORMAPIBridge] handleAPICall: \(method) params: \(parameters)")
        let result: String
        var errorCode: String? = nil

        switch method {
        case "Initialize":
            let (success, error) = dataModel.initialize()
            result = success ? "true" : "false"
            if !success {
                errorCode = error.code(for: version)
            }

        case "Finish", "Terminate":
            let (success, error) = dataModel.terminate()
            result = success ? "true" : "false"
            if !success {
                errorCode = error.code(for: version)
            }

        case "GetValue":
            let element = parameters.first ?? ""
            let (value, error) = dataModel.getValue(element)
            result = value
            if error != .noError {
                errorCode = error.code(for: version)
            }

        case "SetValue":
            let element = parameters.count > 0 ? parameters[0] : ""
            let value = parameters.count > 1 ? parameters[1] : ""
            let (success, error) = dataModel.setValue(element, value: value)
            result = success ? "true" : "false"
            if !success {
                errorCode = error.code(for: version)
            }

        case "Commit":
            let (success, error) = dataModel.commit()
            result = success ? "true" : "false"
            if !success {
                errorCode = error.code(for: version)
            }

        case "GetLastError":
            result = dataModel.getLastError()

        case "GetErrorString":
            let code = parameters.first ?? ""
            result = dataModel.getErrorString(code)

        case "GetDiagnostic":
            let code = parameters.first ?? ""
            result = dataModel.getDiagnostic(code)

        default:
            result = ""
            errorCode = SCORMError.generalException.code(for: version)
        }

        // Log the API call
        let displayMethod = formatMethodName(method)
        let call = APICall(
            method: displayMethod,
            parameters: parameters,
            returnValue: result,
            errorCode: errorCode
        )
        apiCalls.append(call)
        print("[SCORMAPIBridge] Logged call. Total calls: \(apiCalls.count)")

        return result
    }

    /// Format method name based on SCORM version
    private func formatMethodName(_ method: String) -> String {
        switch version {
        case .scorm12:
            // Add LMS prefix for 1.2
            switch method {
            case "Initialize": return "LMSInitialize"
            case "Finish", "Terminate": return "LMSFinish"
            case "GetValue": return "LMSGetValue"
            case "SetValue": return "LMSSetValue"
            case "Commit": return "LMSCommit"
            case "GetLastError": return "LMSGetLastError"
            case "GetErrorString": return "LMSGetErrorString"
            case "GetDiagnostic": return "LMSGetDiagnostic"
            default: return method
            }
        case .scorm2004:
            // Keep as-is for 2004, but map Finish to Terminate
            return method == "Finish" ? "Terminate" : method
        }
    }

    /// Set a user override that persists across reloads
    public func setUserOverride(_ element: String, value: String) {
        userOverrides[element] = value
        dataModel.setValueFromUI(element, value: value)
    }

    /// Clear the API call log
    public func clearLog() {
        apiCalls.removeAll()
    }

    /// Reset the bridge for a new session
    public func reset() {
        dataModel.reset()
        apiCalls.removeAll()
        // Re-apply user overrides after reset
        for (element, value) in userOverrides {
            dataModel.setValueFromUI(element, value: value)
        }
    }

    /// Reload the SCORM package with a fresh session
    public func reloadPackage() {
        reset()
        reloadCounter += 1
    }

    /// Get the current CMI data as a sorted array of key-value pairs (alphabetical)
    public var sortedData: [(key: String, value: String)] {
        dataModel.data.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    /// Get modification times for all data elements
    public var modificationTimes: [String: Date] {
        dataModel.modificationTimes
    }
}
