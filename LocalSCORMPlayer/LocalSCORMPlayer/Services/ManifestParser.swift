import Foundation

/// Result of parsing an imsmanifest.xml file
public struct ManifestInfo {
    public let title: String
    public let version: SCORMVersion
    public let launchFile: String
    public let organizationId: String?
}

/// Parses SCORM imsmanifest.xml files
public final class ManifestParser {

    public enum ParserError: Error, LocalizedError, Equatable {
        case fileNotFound
        case invalidXML
        case missingResource
        case missingLaunchFile
        case unknownVersion

        public var errorDescription: String? {
            switch self {
            case .fileNotFound:
                return "Manifest file not found"
            case .invalidXML:
                return "Invalid XML format in manifest"
            case .missingResource:
                return "No resource found in manifest"
            case .missingLaunchFile:
                return "No launch file (href) found in manifest"
            case .unknownVersion:
                return "Could not determine SCORM version"
            }
        }
    }

    public init() {}

    /// Parse the imsmanifest.xml file at the given URL
    public func parse(manifestURL: URL) throws -> ManifestInfo {
        guard FileManager.default.fileExists(atPath: manifestURL.path) else {
            throw ParserError.fileNotFound
        }

        let data = try Data(contentsOf: manifestURL)
        let parser = XMLParser(data: data)
        let delegate = ManifestXMLDelegate()
        parser.delegate = delegate

        guard parser.parse() else {
            throw ParserError.invalidXML
        }

        guard let launchFile = delegate.launchFile, !launchFile.isEmpty else {
            throw ParserError.missingLaunchFile
        }

        guard let version = delegate.detectedVersion else {
            throw ParserError.unknownVersion
        }

        return ManifestInfo(
            title: delegate.title ?? "",
            version: version,
            launchFile: launchFile,
            organizationId: delegate.organizationId
        )
    }
}

/// XML parser delegate for imsmanifest.xml
private class ManifestXMLDelegate: NSObject, XMLParserDelegate {
    var title: String?
    var launchFile: String?
    var organizationId: String?
    var detectedVersion: SCORMVersion?

    private var currentElement = ""
    private var currentText = ""
    private var inOrganization = false
    private var inItem = false
    private var foundFirstResource = false
    private var identifierref: String?
    private var resources: [String: String] = [:] // identifier -> href

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        currentElement = elementName
        currentText = ""

        // Detect SCORM version from namespace or schema
        if elementName == "manifest" {
            // Check for SCORM 2004 indicators
            if let schemaVersion = attributeDict["version"],
               schemaVersion.contains("2004") {
                detectedVersion = .scorm2004
            }

            // Check namespace for version hints
            let namespaceValues = attributeDict.values.joined(separator: " ")
            if namespaceValues.contains("2004") || namespaceValues.contains("1484.11") {
                detectedVersion = .scorm2004
            } else if namespaceValues.contains("1.2") || (detectedVersion == nil && namespaceValues.contains("adlcp")) {
                detectedVersion = .scorm12
            }
        }

        // Check metadata for schema version
        if elementName == "schemaversion" {
            // Content will be captured in foundCharacters
        }

        if elementName == "organization" {
            inOrganization = true
            organizationId = attributeDict["identifier"]
        }

        if elementName == "item" && inOrganization {
            inItem = true
            if identifierref == nil {
                identifierref = attributeDict["identifierref"]
            }
        }

        if elementName == "resource" {
            let identifier = attributeDict["identifier"] ?? ""
            let href = attributeDict["href"] ?? ""
            resources[identifier] = href

            // If this is the first resource or matches our identifierref, use it
            if !foundFirstResource {
                if let ref = identifierref {
                    if identifier == ref {
                        launchFile = href
                        foundFirstResource = true
                    }
                } else if !href.isEmpty {
                    launchFile = href
                    foundFirstResource = true
                }
            }
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        currentText += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let trimmed = currentText.trimmingCharacters(in: .whitespacesAndNewlines)

        if elementName == "title" && inOrganization && title == nil {
            title = trimmed
        }

        if elementName == "schemaversion" {
            if trimmed.contains("2004") || trimmed.starts(with: "CAM") {
                detectedVersion = .scorm2004
            } else if trimmed == "1.2" {
                detectedVersion = .scorm12
            }
        }

        if elementName == "organization" {
            inOrganization = false
        }

        if elementName == "item" {
            inItem = false
        }

        // After parsing resources, try to resolve the launch file from identifierref
        if elementName == "resources" {
            if launchFile == nil, let ref = identifierref, let href = resources[ref] {
                launchFile = href
            }
        }

        currentElement = ""
    }

    func parserDidEndDocument(_ parser: XMLParser) {
        // Default to SCORM 1.2 if we couldn't detect
        if detectedVersion == nil {
            detectedVersion = .scorm12
        }
    }
}
