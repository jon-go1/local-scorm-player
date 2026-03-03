import Foundation
import Combine

/// Manages the SCORM CMI data model for a session
@MainActor
public final class SCORMDataModel: ObservableObject {
    /// All CMI data elements stored as key-value pairs
    @Published public private(set) var data: [String: String] = [:]

    /// Timestamps for when each element was last modified
    @Published public private(set) var modificationTimes: [String: Date] = [:]

    /// The SCORM version determines which elements are valid
    public let version: SCORMVersion

    /// Whether Initialize has been called
    public private(set) var isInitialized = false

    /// Whether Terminate/Finish has been called
    public private(set) var isTerminated = false

    /// Last error code
    private(set) var lastError: SCORMError = .noError

    public init(version: SCORMVersion) {
        self.version = version
        initializeDefaults()
    }

    /// Set up default values based on version
    private func initializeDefaults() {
        switch version {
        case .scorm12:
            // SCORM 1.2 defaults
            data["cmi.core.student_id"] = "student_001"
            data["cmi.core.student_name"] = "Test Student"
            data["cmi.core.lesson_location"] = ""
            data["cmi.core.lesson_status"] = "not attempted"
            data["cmi.core.credit"] = "credit"
            data["cmi.core.entry"] = "ab-initio"
            data["cmi.core.score.raw"] = ""
            data["cmi.core.score.min"] = ""
            data["cmi.core.score.max"] = ""
            data["cmi.core.total_time"] = "0000:00:00"
            data["cmi.core.lesson_mode"] = "normal"
            data["cmi.core.exit"] = ""
            data["cmi.core.session_time"] = ""
            data["cmi.suspend_data"] = ""
            data["cmi.launch_data"] = ""
            data["cmi.comments"] = ""
            data["cmi.comments_from_lms"] = ""
            data["cmi.student_preference.audio"] = ""
            data["cmi.student_preference.language"] = ""
            data["cmi.student_preference.speed"] = ""
            data["cmi.student_preference.text"] = ""

        case .scorm2004:
            // SCORM 2004 defaults
            data["cmi.learner_id"] = "student_001"
            data["cmi.learner_name"] = "Test Student"
            data["cmi.location"] = ""
            data["cmi.completion_status"] = "unknown"
            data["cmi.success_status"] = "unknown"
            data["cmi.credit"] = "credit"
            data["cmi.entry"] = "ab-initio"
            data["cmi.mode"] = "normal"
            data["cmi.exit"] = ""
            data["cmi.score.scaled"] = ""
            data["cmi.score.raw"] = ""
            data["cmi.score.min"] = ""
            data["cmi.score.max"] = ""
            data["cmi.total_time"] = "PT0H0M0S"
            data["cmi.session_time"] = ""
            data["cmi.suspend_data"] = ""
            data["cmi.launch_data"] = ""
            data["cmi.learner_preference.audio_level"] = "1"
            data["cmi.learner_preference.language"] = ""
            data["cmi.learner_preference.delivery_speed"] = "1"
            data["cmi.learner_preference.audio_captioning"] = "0"
        }
    }

    /// Initialize the session (LMSInitialize / Initialize)
    public func initialize() -> (success: Bool, error: SCORMError) {
        if isInitialized && !isTerminated {
            lastError = .alreadyInitialized
            return (false, lastError)
        }
        if isTerminated {
            lastError = .contentInstanceTerminated
            return (false, lastError)
        }

        isInitialized = true
        lastError = .noError
        return (true, lastError)
    }

    /// Terminate the session (LMSFinish / Terminate)
    public func terminate() -> (success: Bool, error: SCORMError) {
        if !isInitialized {
            lastError = .notInitialized
            return (false, lastError)
        }
        if isTerminated {
            lastError = .contentInstanceTerminated
            return (false, lastError)
        }

        isTerminated = true
        lastError = .noError
        return (true, lastError)
    }

    /// Get a value from the data model
    public func getValue(_ element: String) -> (value: String, error: SCORMError) {
        if !isInitialized {
            lastError = .notInitialized
            return ("", lastError)
        }
        if isTerminated {
            lastError = .contentInstanceTerminated
            return ("", lastError)
        }

        // Handle _children and _count requests
        if element.hasSuffix("._children") {
            let children = getChildren(for: element)
            if children.isEmpty {
                lastError = .dataModelElementNotImplemented
                return ("", lastError)
            }
            lastError = .noError
            return (children, lastError)
        }

        if element.hasSuffix("._count") {
            let count = getCount(for: element)
            lastError = .noError
            return (count, lastError)
        }

        // Check if element exists or is a valid element
        if let value = data[element] {
            lastError = .noError
            return (value, lastError)
        }

        // Check if it's a known but empty element
        if isValidElement(element) {
            lastError = .noError
            return ("", lastError)
        }

        lastError = .dataModelElementNotImplemented
        return ("", lastError)
    }

    /// Set a value in the data model
    public func setValue(_ element: String, value: String) -> (success: Bool, error: SCORMError) {
        if !isInitialized {
            lastError = .notInitialized
            return (false, lastError)
        }
        if isTerminated {
            lastError = .contentInstanceTerminated
            return (false, lastError)
        }

        // Check if element is read-only
        if isReadOnly(element) {
            lastError = .dataModelElementIsReadOnly
            return (false, lastError)
        }

        // Validate the value if needed
        if let validationError = validateValue(element, value: value) {
            lastError = validationError
            return (false, lastError)
        }

        data[element] = value
        modificationTimes[element] = Date()
        lastError = .noError
        return (true, lastError)
    }

    /// Commit data (LMSCommit / Commit)
    public func commit() -> (success: Bool, error: SCORMError) {
        if !isInitialized {
            lastError = .notInitialized
            return (false, lastError)
        }
        if isTerminated {
            lastError = .contentInstanceTerminated
            return (false, lastError)
        }

        // In this local player, commit is a no-op since we're not persisting
        lastError = .noError
        return (true, lastError)
    }

    /// Get the last error code
    public func getLastError() -> String {
        return lastError.code(for: version)
    }

    /// Get error string for a code
    public func getErrorString(_ code: String) -> String {
        return SCORMError.errorString(for: code, version: version)
    }

    /// Get diagnostic info for a code
    public func getDiagnostic(_ code: String) -> String {
        return SCORMError.diagnostic(for: code, version: version)
    }

    /// Set a value directly from the UI, bypassing session state checks
    public func setValueFromUI(_ element: String, value: String) {
        data[element] = value
        modificationTimes[element] = Date()
    }

    /// Reset the data model for a new session
    public func reset() {
        data.removeAll()
        modificationTimes.removeAll()
        isInitialized = false
        isTerminated = false
        lastError = .noError
        initializeDefaults()
    }

    // MARK: - Private Helpers

    private func isValidElement(_ element: String) -> Bool {
        // Check if this is a known data model element pattern
        let knownPrefixes = version == .scorm12
            ? ["cmi.core.", "cmi.suspend_data", "cmi.launch_data", "cmi.comments", "cmi.objectives.", "cmi.student_data.", "cmi.student_preference.", "cmi.interactions."]
            : ["cmi.learner_id", "cmi.learner_name", "cmi.location", "cmi.completion_status", "cmi.success_status", "cmi.score.", "cmi.exit", "cmi.session_time", "cmi.suspend_data", "cmi.launch_data", "cmi.learner_preference.", "cmi.objectives.", "cmi.interactions.", "cmi.comments_from_learner.", "cmi.comments_from_lms."]

        return knownPrefixes.contains { element.hasPrefix($0) || element == $0 }
    }

    private func isReadOnly(_ element: String) -> Bool {
        let readOnlyElements: [String]

        switch version {
        case .scorm12:
            readOnlyElements = [
                "cmi.core.student_id",
                "cmi.core.student_name",
                "cmi.core.credit",
                "cmi.core.entry",
                "cmi.core.total_time",
                "cmi.core.lesson_mode",
                "cmi.launch_data",
                "cmi.comments_from_lms"
            ]
        case .scorm2004:
            readOnlyElements = [
                "cmi.learner_id",
                "cmi.learner_name",
                "cmi.credit",
                "cmi.entry",
                "cmi.mode",
                "cmi.total_time",
                "cmi.launch_data",
                "cmi.learner_preference._children",
                "cmi.completion_threshold",
                "cmi.scaled_passing_score"
            ]
        }

        return readOnlyElements.contains(element) || element.hasSuffix("._children") || element.hasSuffix("._count")
    }

    private func validateValue(_ element: String, value: String) -> SCORMError? {
        // Basic validation for known elements
        switch version {
        case .scorm12:
            if element == "cmi.core.lesson_status" {
                let valid = ["passed", "completed", "failed", "incomplete", "browsed", "not attempted"]
                if !valid.contains(value) {
                    return .dataModelElementValueOutOfRange
                }
            }
        case .scorm2004:
            if element == "cmi.completion_status" {
                let valid = ["completed", "incomplete", "not attempted", "unknown"]
                if !valid.contains(value) {
                    return .dataModelElementValueOutOfRange
                }
            }
            if element == "cmi.success_status" {
                let valid = ["passed", "failed", "unknown"]
                if !valid.contains(value) {
                    return .dataModelElementValueOutOfRange
                }
            }
            if element == "cmi.score.scaled" {
                if let scaled = Double(value), scaled < -1.0 || scaled > 1.0 {
                    return .dataModelElementValueOutOfRange
                }
            }
        }
        return nil
    }

    private func getChildren(for element: String) -> String {
        let basePath = element.replacingOccurrences(of: "._children", with: "")

        switch version {
        case .scorm12:
            switch basePath {
            case "cmi.core":
                return "student_id,student_name,lesson_location,credit,lesson_status,entry,score,total_time,lesson_mode,exit,session_time"
            case "cmi.core.score":
                return "raw,min,max"
            case "cmi.student_data":
                return "mastery_score,max_time_allowed,time_limit_action"
            case "cmi.student_preference":
                return "audio,language,speed,text"
            default:
                return ""
            }
        case .scorm2004:
            switch basePath {
            case "cmi":
                return "learner_id,learner_name,location,completion_status,success_status,score,exit,session_time,suspend_data,launch_data,learner_preference,objectives,interactions"
            case "cmi.score":
                return "scaled,raw,min,max"
            case "cmi.learner_preference":
                return "audio_level,language,delivery_speed,audio_captioning"
            default:
                return ""
            }
        }
    }

    private func getCount(for element: String) -> String {
        let basePath = element.replacingOccurrences(of: "._count", with: "")

        // Count matching indexed elements
        let pattern = basePath + "."
        let indices = Set(data.keys.compactMap { key -> Int? in
            guard key.hasPrefix(pattern) else { return nil }
            let remainder = key.dropFirst(pattern.count)
            guard let dotIndex = remainder.firstIndex(of: ".") ?? remainder.endIndex as String.Index?,
                  let index = Int(remainder.prefix(upTo: dotIndex)) else { return nil }
            return index
        })

        return String(indices.count)
    }
}

/// SCORM error codes
public enum SCORMError: Equatable {
    case noError
    case generalException
    case notInitialized
    case alreadyInitialized
    case contentInstanceTerminated
    case dataModelElementNotImplemented
    case dataModelElementValueNotInitialized
    case dataModelElementIsReadOnly
    case dataModelElementIsWriteOnly
    case dataModelElementTypeMismatch
    case dataModelElementValueOutOfRange
    case dataModelDependencyNotEstablished

    public func code(for version: SCORMVersion) -> String {
        switch version {
        case .scorm12:
            return scorm12Code
        case .scorm2004:
            return scorm2004Code
        }
    }

    public var scorm12Code: String {
        switch self {
        case .noError: return "0"
        case .generalException: return "101"
        case .notInitialized: return "301"
        case .alreadyInitialized: return "101"
        case .contentInstanceTerminated: return "101"
        case .dataModelElementNotImplemented: return "401"
        case .dataModelElementValueNotInitialized: return "101"
        case .dataModelElementIsReadOnly: return "403"
        case .dataModelElementIsWriteOnly: return "404"
        case .dataModelElementTypeMismatch: return "405"
        case .dataModelElementValueOutOfRange: return "405"
        case .dataModelDependencyNotEstablished: return "101"
        }
    }

    public var scorm2004Code: String {
        switch self {
        case .noError: return "0"
        case .generalException: return "101"
        case .notInitialized: return "122"
        case .alreadyInitialized: return "103"
        case .contentInstanceTerminated: return "104"
        case .dataModelElementNotImplemented: return "401"
        case .dataModelElementValueNotInitialized: return "403"
        case .dataModelElementIsReadOnly: return "404"
        case .dataModelElementIsWriteOnly: return "405"
        case .dataModelElementTypeMismatch: return "406"
        case .dataModelElementValueOutOfRange: return "407"
        case .dataModelDependencyNotEstablished: return "408"
        }
    }

    public static func errorString(for code: String, version: SCORMVersion) -> String {
        switch version {
        case .scorm12:
            switch code {
            case "0": return "No Error"
            case "101": return "General Exception"
            case "201": return "Invalid argument error"
            case "202": return "Element cannot have children"
            case "203": return "Element not an array - cannot have count"
            case "301": return "Not initialized"
            case "401": return "Not implemented error"
            case "402": return "Invalid set value, element is a keyword"
            case "403": return "Element is read only"
            case "404": return "Element is write only"
            case "405": return "Incorrect Data Type"
            default: return "Unknown Error"
            }
        case .scorm2004:
            switch code {
            case "0": return "No Error"
            case "101": return "General Exception"
            case "102": return "General Initialization Failure"
            case "103": return "Already Initialized"
            case "104": return "Content Instance Terminated"
            case "111": return "General Termination Failure"
            case "112": return "Termination Before Initialization"
            case "113": return "Termination After Termination"
            case "122": return "Retrieve Data Before Initialization"
            case "123": return "Retrieve Data After Termination"
            case "132": return "Store Data Before Initialization"
            case "133": return "Store Data After Termination"
            case "142": return "Commit Before Initialization"
            case "143": return "Commit After Termination"
            case "201": return "General Argument Error"
            case "301": return "General Get Failure"
            case "351": return "General Set Failure"
            case "391": return "General Commit Failure"
            case "401": return "Undefined Data Model Element"
            case "402": return "Unimplemented Data Model Element"
            case "403": return "Data Model Element Value Not Initialized"
            case "404": return "Data Model Element Is Read Only"
            case "405": return "Data Model Element Is Write Only"
            case "406": return "Data Model Element Type Mismatch"
            case "407": return "Data Model Element Value Out Of Range"
            case "408": return "Data Model Dependency Not Established"
            default: return "Unknown Error"
            }
        }
    }

    public static func diagnostic(for code: String, version: SCORMVersion) -> String {
        return errorString(for: code, version: version)
    }
}
