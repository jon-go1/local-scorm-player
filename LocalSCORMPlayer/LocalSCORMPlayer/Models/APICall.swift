import Foundation

/// Represents a logged SCORM API call
public struct APICall: Identifiable, Equatable {
    public let id = UUID()
    public let timestamp: Date
    public let method: String
    public let parameters: [String]
    public let returnValue: String
    public let errorCode: String?

    /// Whether this call resulted in an error
    public var isError: Bool {
        guard let code = errorCode else { return false }
        return code != "0" && !code.isEmpty
    }

    /// Formatted timestamp for display
    public var formattedTimestamp: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: timestamp)
    }

    /// Full method signature for display
    public var displaySignature: String {
        let params = parameters.joined(separator: ", ")
        return "\(method)(\(params))"
    }

    public init(method: String, parameters: [String] = [], returnValue: String = "", errorCode: String? = nil) {
        self.timestamp = Date()
        self.method = method
        self.parameters = parameters
        self.returnValue = returnValue
        self.errorCode = errorCode
    }
}
