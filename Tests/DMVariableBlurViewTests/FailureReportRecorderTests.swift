import DMVariableBlurView
import Foundation
import XCTest

/// The recorder's waits decide on the reports held after the main queue is served, not on a
/// clock that keeps running while the main queue is held. Failures go to a capturing sink, so
/// the tests read them instead of failing.
final class FailureReportRecorderTests: XCTestCase {
    @MainActor
    func test_waitForReports_mainQueueHeldLongerThanTheTimeout_countsTheReportQueuedBeforeTheHold() async {
        let (sut, failures) = makeSUT()
        holdTheMainQueueThenReport(.effectUnavailable, into: sut, for: 0.6)

        await sut.waitForReports(count: 1, timeout: 0.2)

        XCTAssertEqual(failures.messages, [], "no failure: the report was queued before the hold")
        XCTAssertEqual(sut.reports, [.effectUnavailable], "the report is held")
    }

    @MainActor
    func test_waitForReports_noReportComes_failsAfterTheTimeout() async {
        let (sut, failures) = makeSUT()

        await sut.waitForReports(count: 1, timeout: 0.2)

        XCTAssertEqual(failures.messages, ["0 of 1 reports arrived in 0.2 s"], "the guard names the shortfall")
    }

    @MainActor
    func test_waitForReports_moreReportsThanExpected_failsWithTheReports() async {
        let (sut, failures) = makeSUT()
        Task { @MainActor in sut.record(.effectUnavailable) }
        Task { @MainActor in sut.record(.maskCreationFailed) }

        await sut.waitForReports(count: 1, timeout: 0.2)

        XCTAssertEqual(
            failures.messages,
            ["more reports than the 1 expected: [DMVariableBlurView.DMVariableBlurError.effectUnavailable, "
             + "DMVariableBlurView.DMVariableBlurError.maskCreationFailed]"],
            "the surplus is named"
        )
    }

    @MainActor
    func test_waitForReports_taskIsCancelled_failsInsteadOfSpinning() async {
        let (sut, failures) = makeSUT()
        let wait = Task { @MainActor in await sut.waitForReports(count: 1, timeout: 2) }
        wait.cancel()

        await wait.value

        XCTAssertEqual(failures.messages, ["the wait was cancelled with 0 reports held"], "one failure, then it returns")
    }

    @MainActor
    func test_waitForReports_failure_carriesTheFileAndLineOfTheCaller() async {
        let (sut, failures) = makeSUT()
        let callerLine = #line + 1
        await sut.waitForReports(count: 1, timeout: 0.05)

        XCTAssertEqual(failures.lines, [UInt(callerLine)], "the line of the call that waited")
        XCTAssertEqual(failures.files, ["\(#filePath)"], "the file of the call that waited")
    }

    @MainActor
    func test_waitForNoReport_mainQueueHeldLongerThanTheInterval_seesTheReportQueuedBeforeTheHold() async {
        let (sut, failures) = makeSUT()
        holdTheMainQueueThenReport(.effectUnavailable, into: sut, for: 0.6)

        await sut.waitForNoReport(within: 0.1)

        XCTAssertEqual(
            failures.messages,
            ["a report arrived within 0.1 s: [DMVariableBlurView.DMVariableBlurError.effectUnavailable]"],
            "a report queued before the hold is a report within the interval"
        )
    }

    @MainActor
    func test_waitForNoReport_reportHeldBeforeTheCall_isNotNew() async {
        let (sut, failures) = makeSUT()
        sut.record(.effectUnavailable)

        await sut.waitForNoReport(within: 0.05)

        XCTAssertEqual(failures.messages, [], "only a report after the call counts")
    }

    @MainActor
    func test_waitForNoReport_noReportComes_passes() async {
        let (sut, failures) = makeSUT()

        await sut.waitForNoReport(within: 0.05)

        XCTAssertEqual(failures.messages, [], "nothing arrived, nothing failed")
    }

    @MainActor
    func test_waitForNoReport_taskIsCancelled_failsInsteadOfPassing() async {
        let (sut, failures) = makeSUT()
        let wait = Task { @MainActor in await sut.waitForNoReport(within: 2) }
        wait.cancel()

        await wait.value

        XCTAssertEqual(
            failures.messages,
            ["the wait was cancelled with 0 reports held"],
            "a cancelled absence check is not a pass"
        )
    }

    // MARK: - Helpers

    @MainActor
    private func makeSUT() -> (sut: FailureReportRecorder, failures: CapturedFailures) {
        let failures = CapturedFailures()
        let sut = FailureReportRecorder { message, file, line in
            failures.messages.append(message)
            failures.files.append("\(file)")
            failures.lines.append(line)
        }
        return (sut, failures)
    }

    /// Holds the main queue for `seconds` and queues a report behind the hold, so the report is
    /// recorded only after it. The hold starts when the caller suspends.
    @MainActor
    private func holdTheMainQueueThenReport(
        _ error: DMVariableBlurError,
        into recorder: FailureReportRecorder,
        for seconds: TimeInterval
    ) {
        DispatchQueue.main.async { Thread.sleep(forTimeInterval: seconds) }
        Task { @MainActor in recorder.record(error) }
    }
}

@MainActor
private final class CapturedFailures {
    var messages: [String] = []
    var files: [String] = []
    var lines: [UInt] = []
}
