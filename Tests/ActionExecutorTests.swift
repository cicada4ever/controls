import XCTest
@testable import ControlCenterBuilder

final class ActionExecutorTests: XCTestCase {


    func testUnreadableControlActionsCannotBeOverwritten() {
        let control = ControlConfig(
            name: "Preserve me",
            template: .button,
            actions: [ConfiguredAction(kind: .copyText, parameters: ["text": "original"])]
        )
        let corruptedData = Data("{not-json".utf8)
        control.actionsJSON = corruptedData

        XCTAssertFalse(control.actionsAreReadable)
        XCTAssertTrue(control.actions.isEmpty)

        control.actions = [ConfiguredAction(kind: .copyText, parameters: ["text": "replacement"])]
        XCTAssertEqual(control.actionsJSON, corruptedData)
    }

    func testEveryActionKindHasAnActionDefinition() {
        let registeredKinds = Set(ActionRegistry.all.map(\.kind))
        XCTAssertEqual(registeredKinds, Set(ActionKind.allCases))
    }

    func testTextActionsCanChainPreviousOutput() async {
        let actions = [
            ConfiguredAction(kind: .uppercase, parameters: ["text": "hello Control Center"]),
            ConfiguredAction(kind: .slugify, parameters: ["text": "{{output}}"])
        ]

        let result = await ActionExecutor.shared.executeSequence(actions, targetState: nil)
        XCTAssertTrue(result.succeeded)
        XCTAssertEqual(result.outputValue, "hello-control-center")
    }

    func testPercentageAndRoundingActionsChain() async {
        let actions = [
            ConfiguredAction(kind: .percentage, parameters: ["number": "199.99", "percent": "15"]),
            ConfiguredAction(kind: .roundNumber, parameters: ["number": "{{output}}", "places": "2"])
        ]

        let result = await ActionExecutor.shared.executeSequence(actions, targetState: nil)
        XCTAssertTrue(result.succeeded)
        XCTAssertEqual(result.outputValue, "30")
    }

    func testHTTPActionRegistryExposesSafeMethodOptions() {
        let definition = ActionRegistry.definition(for: .httpRequest)
        XCTAssertEqual(definition.parameters.first(where: { $0.key == "method" })?.defaultValue, "GET")
        XCTAssertEqual(definition.parameters.first(where: { $0.key == "url" })?.isRequired, true)
    }



    func testOutputConditionSkipsNonMatchingStep() async {
        let actions = [
            ConfiguredAction(kind: .uppercase, parameters: ["text": "hello world"]),
            ConfiguredAction(
                kind: .slugify,
                parameters: ["text": "{{output}}"],
                runOnlyWhenOutputEquals: "NOT THE PREVIOUS OUTPUT"
            )
        ]

        let result = await ActionExecutor.shared.executeSequence(actions, targetState: nil)
        XCTAssertTrue(result.succeeded)
        XCTAssertEqual(result.outputValue, "HELLO WORLD")
    }

    func testLegacyConfiguredActionDecodesWithoutNewConditionField() throws {
        let legacy = """
        {
            "id": "00000000-0000-0000-0000-000000000001",
            "kind": "copyText",
            "parameters": {"text": "Saved before output conditions"}
        }
        """
        let decoded = try JSONDecoder().decode(ConfiguredAction.self, from: Data(legacy.utf8))
        XCTAssertNil(decoded.runOnlyWhenOutputEquals)
        XCTAssertEqual(decoded.parameters["text"], "Saved before output conditions")
    }

    func testEmailExtractionDeduplicatesAddresses() async {
        let action = ConfiguredAction(
            kind: .extractEmails,
            parameters: ["text": "Contact a@example.com or b@example.org; a@example.com"]
        )

        let result = await ActionExecutor.shared.executeSequence([action], targetState: nil)
        XCTAssertTrue(result.succeeded)
        XCTAssertEqual(result.outputValue, "a@example.com\nb@example.org")
    }

    func testTrackingParameterCleanupPreservesUsefulQueryItems() async {
        let action = ConfiguredAction(
            kind: .cleanTrackingParameters,
            parameters: ["text": "https://example.com/article?utm_source=newsletter&id=42&fbclid=tracking"]
        )

        let result = await ActionExecutor.shared.executeSequence([action], targetState: nil)
        XCTAssertTrue(result.succeeded)
        XCTAssertEqual(result.outputValue, "https://example.com/article?id=42")
    }

    func testSHA256ActionUsesExpectedDigest() async {
        let action = ConfiguredAction(kind: .sha256Hash, parameters: ["text": "abc"])
        let result = await ActionExecutor.shared.executeSequence([action], targetState: nil)

        XCTAssertTrue(result.succeeded)
        XCTAssertEqual(
            result.outputValue,
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        )
    }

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
