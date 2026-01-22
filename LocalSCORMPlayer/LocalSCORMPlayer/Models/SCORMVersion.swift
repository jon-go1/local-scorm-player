import Foundation

/// Represents the SCORM version detected from a package manifest
public enum SCORMVersion: String, Codable {
    case scorm12 = "1.2"
    case scorm2004 = "2004"

    /// The JavaScript API object name expected by content
    public var apiObjectName: String {
        switch self {
        case .scorm12:
            return "API"
        case .scorm2004:
            return "API_1484_11"
        }
    }

    /// Display name for the UI
    public var displayName: String {
        switch self {
        case .scorm12:
            return "SCORM 1.2"
        case .scorm2004:
            return "SCORM 2004"
        }
    }

    /// Method name prefix (LMS for 1.2, none for 2004)
    public var methodPrefix: String {
        switch self {
        case .scorm12:
            return "LMS"
        case .scorm2004:
            return ""
        }
    }
}
