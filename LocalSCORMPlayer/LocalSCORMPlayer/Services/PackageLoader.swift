import Foundation
import ZIPFoundation

/// Handles loading and extracting SCORM packages
public final class PackageLoader {

    public enum LoaderError: Error, LocalizedError {
        case notAZipFile
        case extractionFailed(String)
        case manifestNotFound
        case invalidPackage(String)

        public var errorDescription: String? {
            switch self {
            case .notAZipFile:
                return "The file is not a valid ZIP archive"
            case .extractionFailed(let reason):
                return "Failed to extract package: \(reason)"
            case .manifestNotFound:
                return "No imsmanifest.xml found in package"
            case .invalidPackage(let reason):
                return "Invalid SCORM package: \(reason)"
            }
        }
    }

    private let fileManager = FileManager.default
    private let manifestParser = ManifestParser()

    /// Temporary directory for extracted packages
    private var tempBaseURL: URL {
        fileManager.temporaryDirectory.appendingPathComponent("LocalSCORMPlayer", isDirectory: true)
    }

    public init() {}

    /// Load a SCORM package from a ZIP file
    public func loadPackage(from zipURL: URL) async throws -> SCORMPackage {
        // Verify it's a ZIP file
        guard zipURL.pathExtension.lowercased() == "zip" else {
            throw LoaderError.notAZipFile
        }

        // Create unique extraction directory
        let extractionID = UUID().uuidString
        let extractionURL = tempBaseURL.appendingPathComponent(extractionID, isDirectory: true)

        // Create the temp directory if needed
        try fileManager.createDirectory(at: tempBaseURL, withIntermediateDirectories: true)

        // Extract the ZIP
        do {
            try fileManager.unzipItem(at: zipURL, to: extractionURL)
        } catch {
            // ZIPFoundation failed — fall back to system unzip
        }

        // If ZIPFoundation didn't produce an extraction directory (e.g. ZIP has
        // extra bytes at the beginning), fall back to /usr/bin/unzip which
        // handles these edge cases.
        if !fileManager.fileExists(atPath: extractionURL.path) {
            try extractWithSystemUnzip(from: zipURL, to: extractionURL)
        }

        // Find the manifest file (might be in root or in a subdirectory)
        let manifestURL = try findManifest(in: extractionURL)

        // The actual package root is where the manifest is
        let packageRoot = manifestURL.deletingLastPathComponent()

        // Parse the manifest
        let manifestInfo: ManifestInfo
        do {
            manifestInfo = try manifestParser.parse(manifestURL: manifestURL)
        } catch {
            throw LoaderError.invalidPackage(error.localizedDescription)
        }

        // Verify launch file exists
        let launchURL = packageRoot.appendingPathComponent(manifestInfo.launchFile)
        guard fileManager.fileExists(atPath: launchURL.path) else {
            throw LoaderError.invalidPackage("Launch file '\(manifestInfo.launchFile)' not found")
        }

        return SCORMPackage(
            sourceURL: zipURL,
            extractedURL: packageRoot,
            launchFile: manifestInfo.launchFile,
            version: manifestInfo.version,
            title: manifestInfo.title,
            organizationId: manifestInfo.organizationId
        )
    }

    /// Fall back to /usr/bin/unzip for ZIP files that ZIPFoundation can't handle
    private func extractWithSystemUnzip(from zipURL: URL, to destinationURL: URL) throws {
        try fileManager.createDirectory(at: destinationURL, withIntermediateDirectories: true)

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        process.arguments = ["-o", "-q", zipURL.path, "-d", destinationURL.path]

        let errorPipe = Pipe()
        process.standardError = errorPipe
        process.standardOutput = FileHandle.nullDevice

        try process.run()
        process.waitUntilExit()

        // unzip returns 0 on success, 1 on warnings (like extra bytes) — both are OK
        guard process.terminationStatus <= 1 else {
            let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            let errorMessage = String(data: errorData, encoding: .utf8) ?? "Unknown error"
            throw LoaderError.extractionFailed(errorMessage)
        }
    }

    /// Find imsmanifest.xml in the extraction directory
    private func findManifest(in directory: URL) throws -> URL {
        // First check the root
        let rootManifest = directory.appendingPathComponent("imsmanifest.xml")
        if fileManager.fileExists(atPath: rootManifest.path) {
            return rootManifest
        }

        // Check one level deep (some ZIP files have a single folder at root)
        let contents = try fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )

        for item in contents {
            var isDirectory: ObjCBool = false
            if fileManager.fileExists(atPath: item.path, isDirectory: &isDirectory),
               isDirectory.boolValue {
                let nestedManifest = item.appendingPathComponent("imsmanifest.xml")
                if fileManager.fileExists(atPath: nestedManifest.path) {
                    return nestedManifest
                }
            }
        }

        throw LoaderError.manifestNotFound
    }

    /// Clean up all extracted packages
    public func cleanupAll() {
        try? fileManager.removeItem(at: tempBaseURL)
    }

    /// Clean up a specific extracted package
    public func cleanup(package: SCORMPackage) {
        // Navigate up to find the extraction ID directory
        let extractionDir = package.extractedURL.deletingLastPathComponent()
        if extractionDir.path.hasPrefix(tempBaseURL.path) {
            try? fileManager.removeItem(at: extractionDir)
        } else {
            try? fileManager.removeItem(at: package.extractedURL)
        }
    }
}
