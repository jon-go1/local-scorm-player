import XCTest
@testable import LocalSCORMPlayerCore

@MainActor
final class SCORMDataModelTests: XCTestCase {

    // MARK: - SCORM 1.2 Tests

    func testInitialize12() async {
        let dataModel = SCORMDataModel(version: .scorm12)

        // Should succeed on first call
        let (success1, error1) = dataModel.initialize()
        XCTAssertTrue(success1)
        XCTAssertEqual(error1, .noError)

        // Should fail on second call (already initialized)
        let (success2, error2) = dataModel.initialize()
        XCTAssertFalse(success2)
        XCTAssertEqual(error2, .alreadyInitialized)
    }

    func testTerminate12() async {
        let dataModel = SCORMDataModel(version: .scorm12)

        // Should fail before initialization
        let (success1, error1) = dataModel.terminate()
        XCTAssertFalse(success1)
        XCTAssertEqual(error1, .notInitialized)

        // Initialize first
        _ = dataModel.initialize()

        // Should succeed after initialization
        let (success2, error2) = dataModel.terminate()
        XCTAssertTrue(success2)
        XCTAssertEqual(error2, .noError)

        // Should fail after termination
        let (success3, error3) = dataModel.terminate()
        XCTAssertFalse(success3)
        XCTAssertEqual(error3, .contentInstanceTerminated)
    }

    func testGetValue12() async {
        let dataModel = SCORMDataModel(version: .scorm12)

        // Should fail before initialization
        let (value1, error1) = dataModel.getValue("cmi.core.student_id")
        XCTAssertEqual(value1, "")
        XCTAssertEqual(error1, .notInitialized)

        // Initialize
        _ = dataModel.initialize()

        // Should return default value
        let (value2, error2) = dataModel.getValue("cmi.core.student_id")
        XCTAssertEqual(value2, "student_001")
        XCTAssertEqual(error2, .noError)

        // Unknown element should return error
        let (value3, error3) = dataModel.getValue("cmi.unknown.element")
        XCTAssertEqual(value3, "")
        XCTAssertEqual(error3, .dataModelElementNotImplemented)
    }

    func testSetValue12() async {
        let dataModel = SCORMDataModel(version: .scorm12)
        _ = dataModel.initialize()

        // Should succeed for writable element
        let (success1, error1) = dataModel.setValue("cmi.core.lesson_location", value: "page1")
        XCTAssertTrue(success1)
        XCTAssertEqual(error1, .noError)

        // Verify the value was set
        let (value, _) = dataModel.getValue("cmi.core.lesson_location")
        XCTAssertEqual(value, "page1")

        // Should fail for read-only element
        let (success2, error2) = dataModel.setValue("cmi.core.student_id", value: "new_id")
        XCTAssertFalse(success2)
        XCTAssertEqual(error2, .dataModelElementIsReadOnly)
    }

    func testLessonStatus12Validation() async {
        let dataModel = SCORMDataModel(version: .scorm12)
        _ = dataModel.initialize()

        // Valid status should succeed
        let (success1, _) = dataModel.setValue("cmi.core.lesson_status", value: "completed")
        XCTAssertTrue(success1)

        // Invalid status should fail
        let (success2, error2) = dataModel.setValue("cmi.core.lesson_status", value: "invalid_status")
        XCTAssertFalse(success2)
        XCTAssertEqual(error2, .dataModelElementValueOutOfRange)
    }

    // MARK: - SCORM 2004 Tests

    func testInitialize2004() async {
        let dataModel = SCORMDataModel(version: .scorm2004)

        let (success, error) = dataModel.initialize()
        XCTAssertTrue(success)
        XCTAssertEqual(error, .noError)
    }

    func testGetValue2004() async {
        let dataModel = SCORMDataModel(version: .scorm2004)
        _ = dataModel.initialize()

        // Should return 2004-specific element
        let (value, error) = dataModel.getValue("cmi.learner_id")
        XCTAssertEqual(value, "student_001")
        XCTAssertEqual(error, .noError)
    }

    func testCompletionStatus2004Validation() async {
        let dataModel = SCORMDataModel(version: .scorm2004)
        _ = dataModel.initialize()

        // Valid status should succeed
        let (success1, _) = dataModel.setValue("cmi.completion_status", value: "completed")
        XCTAssertTrue(success1)

        // Invalid status should fail
        let (success2, error2) = dataModel.setValue("cmi.completion_status", value: "finished")
        XCTAssertFalse(success2)
        XCTAssertEqual(error2, .dataModelElementValueOutOfRange)
    }

    func testSuccessStatus2004Validation() async {
        let dataModel = SCORMDataModel(version: .scorm2004)
        _ = dataModel.initialize()

        // Valid status should succeed
        let (success1, _) = dataModel.setValue("cmi.success_status", value: "passed")
        XCTAssertTrue(success1)

        // Invalid status should fail
        let (success2, error2) = dataModel.setValue("cmi.success_status", value: "completed")
        XCTAssertFalse(success2)
        XCTAssertEqual(error2, .dataModelElementValueOutOfRange)
    }

    func testScoreScaled2004Validation() async {
        let dataModel = SCORMDataModel(version: .scorm2004)
        _ = dataModel.initialize()

        // Valid scaled score should succeed
        let (success1, _) = dataModel.setValue("cmi.score.scaled", value: "0.85")
        XCTAssertTrue(success1)

        // Edge values should succeed
        let (success2, _) = dataModel.setValue("cmi.score.scaled", value: "-1")
        XCTAssertTrue(success2)

        let (success3, _) = dataModel.setValue("cmi.score.scaled", value: "1")
        XCTAssertTrue(success3)

        // Out of range should fail
        let (success4, error4) = dataModel.setValue("cmi.score.scaled", value: "1.5")
        XCTAssertFalse(success4)
        XCTAssertEqual(error4, .dataModelElementValueOutOfRange)
    }

    // MARK: - Error Code Tests

    func testErrorCodes12() async {
        let dataModel = SCORMDataModel(version: .scorm12)

        XCTAssertEqual(dataModel.getLastError(), "0") // No error initially

        // Trigger an error
        _ = dataModel.getValue("cmi.test")
        XCTAssertEqual(dataModel.getLastError(), "301") // Not initialized

        _ = dataModel.initialize()
        _ = dataModel.getValue("cmi.nonexistent")
        XCTAssertEqual(dataModel.getLastError(), "401") // Not implemented
    }

    func testErrorCodes2004() async {
        let dataModel = SCORMDataModel(version: .scorm2004)

        // Trigger not initialized error
        _ = dataModel.getValue("cmi.learner_id")
        XCTAssertEqual(dataModel.getLastError(), "122") // Retrieve Data Before Initialization
    }

    // MARK: - Children and Count Tests

    func testGetChildren12() async {
        let dataModel = SCORMDataModel(version: .scorm12)
        _ = dataModel.initialize()

        let (children, error) = dataModel.getValue("cmi.core._children")
        XCTAssertEqual(error, .noError)
        XCTAssertTrue(children.contains("student_id"))
        XCTAssertTrue(children.contains("lesson_status"))
    }

    func testGetChildren2004() async {
        let dataModel = SCORMDataModel(version: .scorm2004)
        _ = dataModel.initialize()

        let (children, error) = dataModel.getValue("cmi.score._children")
        XCTAssertEqual(error, .noError)
        XCTAssertTrue(children.contains("scaled"))
        XCTAssertTrue(children.contains("raw"))
    }

    // MARK: - Reset Test

    func testReset() async {
        let dataModel = SCORMDataModel(version: .scorm12)
        _ = dataModel.initialize()
        _ = dataModel.setValue("cmi.core.lesson_location", value: "page5")

        dataModel.reset()

        XCTAssertFalse(dataModel.isInitialized)
        XCTAssertFalse(dataModel.isTerminated)

        // After reset, should need to initialize again
        let (_, error) = dataModel.getValue("cmi.core.lesson_location")
        XCTAssertEqual(error, .notInitialized)
    }
}
