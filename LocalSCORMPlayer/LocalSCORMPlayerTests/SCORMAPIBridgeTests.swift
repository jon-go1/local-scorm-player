import XCTest
@testable import LocalSCORMPlayerCore

@MainActor
final class SCORMAPIBridgeTests: XCTestCase {

    // MARK: - SCORM 1.2 Bridge Tests

    func testInitialize12() async {
        let bridge = SCORMAPIBridge(version: .scorm12)

        let result = bridge.handleAPICall(method: "Initialize", parameters: [""])
        XCTAssertEqual(result, "true")

        // Check log
        XCTAssertEqual(bridge.apiCalls.count, 1)
        XCTAssertEqual(bridge.apiCalls[0].method, "LMSInitialize")
    }

    func testGetSetValue12() async {
        let bridge = SCORMAPIBridge(version: .scorm12)

        // Initialize first
        _ = bridge.handleAPICall(method: "Initialize", parameters: [""])

        // Set a value
        let setResult = bridge.handleAPICall(method: "SetValue", parameters: ["cmi.core.lesson_location", "page1"])
        XCTAssertEqual(setResult, "true")

        // Get the value back
        let getResult = bridge.handleAPICall(method: "GetValue", parameters: ["cmi.core.lesson_location"])
        XCTAssertEqual(getResult, "page1")

        // Check log has 3 entries
        XCTAssertEqual(bridge.apiCalls.count, 3)
        XCTAssertEqual(bridge.apiCalls[1].method, "LMSSetValue")
        XCTAssertEqual(bridge.apiCalls[2].method, "LMSGetValue")
    }

    func testFinish12() async {
        let bridge = SCORMAPIBridge(version: .scorm12)

        _ = bridge.handleAPICall(method: "Initialize", parameters: [""])
        let result = bridge.handleAPICall(method: "Finish", parameters: [""])
        XCTAssertEqual(result, "true")

        XCTAssertEqual(bridge.apiCalls.last?.method, "LMSFinish")
    }

    func testCommit12() async {
        let bridge = SCORMAPIBridge(version: .scorm12)

        _ = bridge.handleAPICall(method: "Initialize", parameters: [""])
        let result = bridge.handleAPICall(method: "Commit", parameters: [""])
        XCTAssertEqual(result, "true")

        XCTAssertEqual(bridge.apiCalls.last?.method, "LMSCommit")
    }

    func testGetLastError12() async {
        let bridge = SCORMAPIBridge(version: .scorm12)

        // Without initialization
        let error = bridge.handleAPICall(method: "GetLastError", parameters: [])
        // After a getValue call fails, error should be set
        _ = bridge.handleAPICall(method: "GetValue", parameters: ["cmi.core.student_id"])
        let error2 = bridge.handleAPICall(method: "GetLastError", parameters: [])
        XCTAssertEqual(error2, "301") // Not initialized
    }

    func testGetErrorString12() async {
        let bridge = SCORMAPIBridge(version: .scorm12)

        let result = bridge.handleAPICall(method: "GetErrorString", parameters: ["0"])
        XCTAssertEqual(result, "No Error")

        let result2 = bridge.handleAPICall(method: "GetErrorString", parameters: ["301"])
        XCTAssertEqual(result2, "Not initialized")
    }

    // MARK: - SCORM 2004 Bridge Tests

    func testInitialize2004() async {
        let bridge = SCORMAPIBridge(version: .scorm2004)

        let result = bridge.handleAPICall(method: "Initialize", parameters: [""])
        XCTAssertEqual(result, "true")

        // Check log shows 2004 method name
        XCTAssertEqual(bridge.apiCalls[0].method, "Initialize")
    }

    func testTerminate2004() async {
        let bridge = SCORMAPIBridge(version: .scorm2004)

        _ = bridge.handleAPICall(method: "Initialize", parameters: [""])
        let result = bridge.handleAPICall(method: "Terminate", parameters: [""])
        XCTAssertEqual(result, "true")

        XCTAssertEqual(bridge.apiCalls.last?.method, "Terminate")
    }

    func testGetSetValue2004() async {
        let bridge = SCORMAPIBridge(version: .scorm2004)

        _ = bridge.handleAPICall(method: "Initialize", parameters: [""])

        let setResult = bridge.handleAPICall(method: "SetValue", parameters: ["cmi.location", "module2"])
        XCTAssertEqual(setResult, "true")

        let getResult = bridge.handleAPICall(method: "GetValue", parameters: ["cmi.location"])
        XCTAssertEqual(getResult, "module2")
    }

    func testGetLastError2004() async {
        let bridge = SCORMAPIBridge(version: .scorm2004)

        _ = bridge.handleAPICall(method: "GetValue", parameters: ["cmi.learner_id"])
        let error = bridge.handleAPICall(method: "GetLastError", parameters: [])
        XCTAssertEqual(error, "122") // Retrieve Data Before Initialization
    }

    // MARK: - Log Management Tests

    func testClearLog() async {
        let bridge = SCORMAPIBridge(version: .scorm12)

        _ = bridge.handleAPICall(method: "Initialize", parameters: [""])
        _ = bridge.handleAPICall(method: "GetValue", parameters: ["cmi.core.student_id"])
        XCTAssertEqual(bridge.apiCalls.count, 2)

        bridge.clearLog()
        XCTAssertEqual(bridge.apiCalls.count, 0)
    }

    func testReset() async {
        let bridge = SCORMAPIBridge(version: .scorm12)

        _ = bridge.handleAPICall(method: "Initialize", parameters: [""])
        _ = bridge.handleAPICall(method: "SetValue", parameters: ["cmi.core.lesson_location", "page5"])

        bridge.reset()

        // Log should be cleared
        XCTAssertEqual(bridge.apiCalls.count, 0)

        // Data model should be reset (need to initialize again)
        let result = bridge.handleAPICall(method: "GetValue", parameters: ["cmi.core.lesson_location"])
        XCTAssertEqual(result, "") // Will be empty due to not initialized
    }

    // MARK: - Error Logging Tests

    func testErrorsAreLogged() async {
        let bridge = SCORMAPIBridge(version: .scorm12)

        // Try to get value without initializing
        _ = bridge.handleAPICall(method: "GetValue", parameters: ["cmi.core.student_id"])

        XCTAssertEqual(bridge.apiCalls.count, 1)
        XCTAssertTrue(bridge.apiCalls[0].isError)
        XCTAssertEqual(bridge.apiCalls[0].errorCode, "301")
    }

    // MARK: - Sorted Data Tests

    func testSortedData() async {
        let bridge = SCORMAPIBridge(version: .scorm12)
        _ = bridge.handleAPICall(method: "Initialize", parameters: [""])

        let sortedData = bridge.sortedData

        // Should contain default elements
        XCTAssertTrue(sortedData.contains { $0.key == "cmi.core.student_id" })
        XCTAssertTrue(sortedData.contains { $0.key == "cmi.core.lesson_status" })

        // Should be sorted alphabetically
        let keys = sortedData.map { $0.key }
        XCTAssertEqual(keys, keys.sorted())
    }
}
