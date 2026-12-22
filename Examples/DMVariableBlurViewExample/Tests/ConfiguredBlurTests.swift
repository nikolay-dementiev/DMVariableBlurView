import DMVariableBlurView
import XCTest

/// How the launch arguments of the configured scene are read: what is passed on as it is, what
/// stays to the library, and what is reported as wrong.
final class ConfiguredBlurTests: XCTestCase {
    func test_read_noBlurArguments_leavesEveryValueToTheLibrary() {
        let reading = ConfiguredBlur.read(from: ["-uiTestScene", "configured"])

        XCTAssertEqual(reading, .blur(ConfiguredBlur()))
    }

    func test_read_everyValue_passesEachOneOn() {
        let reading = ConfiguredBlur.read(
            from: ["-maxBlurRadius", "8.5", "-direction", "bottom", "-startOffset", "0.25"]
        )

        XCTAssertEqual(
            reading,
            .blur(ConfiguredBlur(maxBlurRadius: 8.5, direction: .blurredBottomClearTop, startOffset: 0.25))
        )
    }

    func test_read_directionNames_mapToTheDirectionsOfTheLibrary() {
        XCTAssertEqual(direction(["-direction", "top"]), .blurredTopClearBottom, "top")
        XCTAssertEqual(direction(["-direction", "bottom"]), .blurredBottomClearTop, "bottom")
        XCTAssertEqual(direction(["-direction", "center"]), .blurredCenterClearTopBottom(), "center keeps the default band")
        XCTAssertEqual(direction(["-direction", "full"]), .blurredFully, "full")
    }

    func test_read_centerBandWithCenter_isTheProportionOfTheBand() {
        XCTAssertEqual(
            direction(["-direction", "center", "-centerBand", "0.6"]),
            .blurredCenterClearTopBottom(centerBandProportion: 0.6)
        )
    }

    /// The center band is the default direction of the library, so a band without a direction
    /// is not a contradiction.
    func test_read_centerBandWithoutDirection_isTheCenterDirectionWithThatBand() {
        XCTAssertEqual(
            direction(["-centerBand", "0.6"]),
            .blurredCenterClearTopBottom(centerBandProportion: 0.6)
        )
    }

    /// The library rejects these values and the scene shows its report, so they must reach it.
    func test_read_valuesTheLibraryRejects_arePassedOnUnchanged() {
        let reading = ConfiguredBlur.read(
            from: ["-maxBlurRadius", "-1", "-direction", "center", "-centerBand", "2", "-startOffset", "inf"]
        )

        XCTAssertEqual(
            reading,
            .blur(ConfiguredBlur(
                maxBlurRadius: -1,
                direction: .blurredCenterClearTopBottom(centerBandProportion: 2),
                startOffset: .infinity
            ))
        )
    }

    func test_read_valueThatIsAnotherArgument_isTheValueNotTheNextArgument() {
        let reading = ConfiguredBlur.read(from: ["-maxBlurRadius", "-direction", "top"])

        XCTAssertEqual(reading, .problems([.notANumber(argument: "-maxBlurRadius", value: "-direction")]))
    }

    func test_read_textThatIsNoNumber_namesTheArgumentAndTheValue() {
        let reading = ConfiguredBlur.read(from: ["-startOffset", "a lot"])

        XCTAssertEqual(reading, .problems([.notANumber(argument: "-startOffset", value: "a lot")]))
    }

    func test_read_unknownDirection_namesTheValue() {
        let reading = ConfiguredBlur.read(from: ["-direction", "diagonal"])

        XCTAssertEqual(reading, .problems([.unknownDirection("diagonal")]))
    }

    func test_read_argumentWithoutValue_namesTheArgument() {
        XCTAssertEqual(
            ConfiguredBlur.read(from: ["-direction"]),
            .problems([.missingValue(argument: "-direction")]),
            "-direction as the last argument"
        )
        XCTAssertEqual(
            ConfiguredBlur.read(from: ["-uiTestScene", "configured", "-maxBlurRadius"]),
            .problems([.missingValue(argument: "-maxBlurRadius")]),
            "-maxBlurRadius as the last argument"
        )
    }

    func test_read_centerBandWithAnotherDirection_isAProblemForEachOfThem() {
        for name in ["top", "bottom", "full"] {
            XCTAssertEqual(
                ConfiguredBlur.read(from: ["-direction", name, "-centerBand", "0.5"]),
                .problems([.centerBandWithoutCenterDirection(direction: name)]),
                "-centerBand with -direction \(name)"
            )
        }
    }

    func test_read_severalWrongArguments_reportsAllOfThem() {
        let reading = ConfiguredBlur.read(from: ["-maxBlurRadius", "x", "-direction", "diagonal", "-startOffset", "y"])

        guard case .problems(let problems) = reading else {
            return XCTFail("the arguments are wrong, but the reading is \(reading)")
        }
        XCTAssertEqual(problems.count, 3, "one problem for each wrong argument: \(problems)")
        XCTAssertTrue(problems.contains(.notANumber(argument: "-maxBlurRadius", value: "x")), "-maxBlurRadius: \(problems)")
        XCTAssertTrue(problems.contains(.unknownDirection("diagonal")), "-direction: \(problems)")
        XCTAssertTrue(problems.contains(.notANumber(argument: "-startOffset", value: "y")), "-startOffset: \(problems)")
    }

    func test_message_everyProblem_namesTheArgumentAndTheValue() {
        XCTAssertTrue(
            ConfiguredBlurProblem.notANumber(argument: "-startOffset", value: "a lot").message
                .contains("-startOffset is \"a lot\""),
            "a value that is no number"
        )
        XCTAssertTrue(
            ConfiguredBlurProblem.unknownDirection("diagonal").message.contains("\"diagonal\""),
            "an unknown direction"
        )
        XCTAssertTrue(
            ConfiguredBlurProblem.missingValue(argument: "-direction").message.contains("-direction has no value"),
            "a missing value"
        )
        XCTAssertTrue(
            ConfiguredBlurProblem.centerBandWithoutCenterDirection(direction: "top").message.contains("\"top\""),
            "a band with another direction"
        )
    }

    // MARK: - Helpers

    private func direction(_ arguments: [String]) -> DMVariableBlurDirection? {
        guard case .blur(let blur) = ConfiguredBlur.read(from: arguments) else { return nil }
        return blur.direction
    }
}
