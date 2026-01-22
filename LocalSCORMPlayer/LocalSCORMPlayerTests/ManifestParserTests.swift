import XCTest
@testable import LocalSCORMPlayerCore

final class ManifestParserTests: XCTestCase {

    var parser: ManifestParser!
    var tempDirectory: URL!

    override func setUp() {
        super.setUp()
        parser = ManifestParser()
        tempDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDirectory)
        super.tearDown()
    }

    // MARK: - SCORM 1.2 Manifest Tests

    func testParseSCORM12Manifest() throws {
        let manifestContent = """
        <?xml version="1.0" encoding="UTF-8"?>
        <manifest identifier="test_manifest" version="1.0"
                  xmlns="http://www.imsproject.org/xsd/imscp_rootv1p1p2"
                  xmlns:adlcp="http://www.adlnet.org/xsd/adlcp_rootv1p2">
          <metadata>
            <schema>ADL SCORM</schema>
            <schemaversion>1.2</schemaversion>
          </metadata>
          <organizations default="default_org">
            <organization identifier="default_org">
              <title>Test Course 1.2</title>
              <item identifier="item_1" identifierref="resource_1">
                <title>Lesson 1</title>
              </item>
            </organization>
          </organizations>
          <resources>
            <resource identifier="resource_1" type="webcontent" adlcp:scormtype="sco" href="index.html">
              <file href="index.html"/>
            </resource>
          </resources>
        </manifest>
        """

        let manifestURL = tempDirectory.appendingPathComponent("imsmanifest.xml")
        try manifestContent.write(to: manifestURL, atomically: true, encoding: .utf8)

        let info = try parser.parse(manifestURL: manifestURL)

        XCTAssertEqual(info.version, .scorm12)
        XCTAssertEqual(info.title, "Test Course 1.2")
        XCTAssertEqual(info.launchFile, "index.html")
        XCTAssertEqual(info.organizationId, "default_org")
    }

    // MARK: - SCORM 2004 Manifest Tests

    func testParseSCORM2004Manifest() throws {
        let manifestContent = """
        <?xml version="1.0" encoding="UTF-8"?>
        <manifest identifier="test_manifest_2004"
                  xmlns="http://www.imsglobal.org/xsd/imscp_v1p1"
                  xmlns:adlcp="http://www.adlnet.org/xsd/adlcp_v1p3"
                  xmlns:adlnav="http://www.adlnet.org/xsd/adlnav_v1p3"
                  xmlns:imsss="http://www.imsglobal.org/xsd/imsss">
          <metadata>
            <schema>ADL SCORM</schema>
            <schemaversion>2004 4th Edition</schemaversion>
          </metadata>
          <organizations default="org_1">
            <organization identifier="org_1">
              <title>Test Course 2004</title>
              <item identifier="item_1" identifierref="res_1">
                <title>Module 1</title>
              </item>
            </organization>
          </organizations>
          <resources>
            <resource identifier="res_1" type="webcontent" adlcp:scormType="sco" href="content/start.html">
              <file href="content/start.html"/>
            </resource>
          </resources>
        </manifest>
        """

        let manifestURL = tempDirectory.appendingPathComponent("imsmanifest.xml")
        try manifestContent.write(to: manifestURL, atomically: true, encoding: .utf8)

        let info = try parser.parse(manifestURL: manifestURL)

        XCTAssertEqual(info.version, .scorm2004)
        XCTAssertEqual(info.title, "Test Course 2004")
        XCTAssertEqual(info.launchFile, "content/start.html")
    }

    // MARK: - Error Handling Tests

    func testMissingManifestFile() {
        let nonExistentURL = tempDirectory.appendingPathComponent("nonexistent.xml")

        XCTAssertThrowsError(try parser.parse(manifestURL: nonExistentURL)) { error in
            XCTAssertEqual((error as? ManifestParser.ParserError), .fileNotFound)
        }
    }

    func testInvalidXML() throws {
        let invalidContent = "This is not valid XML"
        let manifestURL = tempDirectory.appendingPathComponent("imsmanifest.xml")
        try invalidContent.write(to: manifestURL, atomically: true, encoding: .utf8)

        XCTAssertThrowsError(try parser.parse(manifestURL: manifestURL)) { error in
            XCTAssertEqual((error as? ManifestParser.ParserError), .invalidXML)
        }
    }

    func testMissingLaunchFile() throws {
        let manifestContent = """
        <?xml version="1.0" encoding="UTF-8"?>
        <manifest identifier="test_manifest">
          <organizations default="org_1">
            <organization identifier="org_1">
              <title>No Launch File</title>
            </organization>
          </organizations>
          <resources>
          </resources>
        </manifest>
        """

        let manifestURL = tempDirectory.appendingPathComponent("imsmanifest.xml")
        try manifestContent.write(to: manifestURL, atomically: true, encoding: .utf8)

        XCTAssertThrowsError(try parser.parse(manifestURL: manifestURL)) { error in
            XCTAssertEqual((error as? ManifestParser.ParserError), .missingLaunchFile)
        }
    }

    // MARK: - Edge Cases

    func testManifestWithoutTitle() throws {
        let manifestContent = """
        <?xml version="1.0" encoding="UTF-8"?>
        <manifest identifier="test">
          <metadata>
            <schemaversion>1.2</schemaversion>
          </metadata>
          <organizations default="org">
            <organization identifier="org">
            </organization>
          </organizations>
          <resources>
            <resource identifier="r1" href="index.html"/>
          </resources>
        </manifest>
        """

        let manifestURL = tempDirectory.appendingPathComponent("imsmanifest.xml")
        try manifestContent.write(to: manifestURL, atomically: true, encoding: .utf8)

        let info = try parser.parse(manifestURL: manifestURL)

        XCTAssertEqual(info.title, "")
        XCTAssertEqual(info.launchFile, "index.html")
    }

    func testManifestWithMultipleResources() throws {
        let manifestContent = """
        <?xml version="1.0" encoding="UTF-8"?>
        <manifest identifier="test">
          <metadata>
            <schemaversion>1.2</schemaversion>
          </metadata>
          <organizations default="org">
            <organization identifier="org">
              <title>Multi Resource Course</title>
              <item identifier="i1" identifierref="r2"/>
            </organization>
          </organizations>
          <resources>
            <resource identifier="r1" href="other.html"/>
            <resource identifier="r2" href="correct.html"/>
            <resource identifier="r3" href="another.html"/>
          </resources>
        </manifest>
        """

        let manifestURL = tempDirectory.appendingPathComponent("imsmanifest.xml")
        try manifestContent.write(to: manifestURL, atomically: true, encoding: .utf8)

        let info = try parser.parse(manifestURL: manifestURL)

        XCTAssertEqual(info.launchFile, "correct.html")
    }
}
