import XCTest
@testable import ControlCenterBuilder

final class ActionExecutorTests: XCTestCase {
    func testArithmeticParserBasicOperations() throws {
        XCTAssertEqual(try ArithmeticParser.evaluate("2 + 3 * 4"), 14)
        XCTAssertEqual(try ArithmeticParser.evaluate("(2 + 3) * 4"), 20)
        XCTAssertEqual(try ArithmeticParser.evaluate("-5 + 12 / 4"), -2)
        XCTAssertEqual(try ArithmeticParser.evaluate("7.5 * 2"), 15)
    }

    func testArithmeticParserRejectsDivisionByZero() {
        XCTAssertThrowsError(try ArithmeticParser.evaluate("10 / 0"))
    }

    func testRandomNumberBoundsValidation() async {
        let bad = await ActionExecutor.shared.generateRandomNumber(parameters: ["min": "10", "max": "5"])
        XCTAssertFalse(bad.succeeded)

        let good = await ActionExecutor.shared.generateRandomNumber(parameters: ["min": "1", "max": "1"])
        XCTAssertTrue(good.succeeded)
        XCTAssertEqual(good.outputValue, "1")
    }

    func testSequenceChainingAndStateFiltering() async {
        let actions = [
            ConfiguredAction(kind: .calculateExpression, parameters: ["expression": "6 * 7"], runOnlyWhenStateMatches: true),
            ConfiguredAction(kind: .calculateExpression, parameters: ["expression": "{{output}} + 8"], runOnlyWhenStateMatches: true),
            ConfiguredAction(kind: .calculateExpression, parameters: ["expression": "100 - 1"], runOnlyWhenStateMatches: false)
        ]

        let onResult = await ActionExecutor.shared.executeSequence(actions, targetState: true)
        XCTAssertTrue(onResult.succeeded)
        XCTAssertEqual(onResult.outputValue, "50")

        let offResult = await ActionExecutor.shared.executeSequence(actions, targetState: false)
        XCTAssertTrue(offResult.succeeded)
        XCTAssertEqual(offResult.outputValue, "99")
    }
}
