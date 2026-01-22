import Foundation

/// Represents a loaded SCORM package
public struct SCORMPackage: Identifiable, Equatable {
    public let id = UUID()

    public static func == (lhs: SCORMPackage, rhs: SCORMPackage) -> Bool {
        lhs.id == rhs.id
    }

    /// Original ZIP file URL
    public let sourceURL: URL

    /// Directory where package was extracted
    public let extractedURL: URL

    /// Path to the launch file (relative to extractedURL)
    public let launchFile: String

    /// Detected SCORM version
    public let version: SCORMVersion

    /// Package title from manifest
    public let title: String

    /// Organization identifier from manifest
    public let organizationId: String?

    /// Full URL to the launch file
    public var launchURL: URL {
        extractedURL.appendingPathComponent(launchFile)
    }

    /// Display name (title or filename if no title)
    public var displayName: String {
        if title.isEmpty {
            return sourceURL.deletingPathExtension().lastPathComponent
        }
        return title
    }

    public init(sourceURL: URL, extractedURL: URL, launchFile: String, version: SCORMVersion, title: String, organizationId: String?) {
        self.sourceURL = sourceURL
        self.extractedURL = extractedURL
        self.launchFile = launchFile
        self.version = version
        self.title = title
        self.organizationId = organizationId
    }
}
