import DMVariableBlurView
import Foundation
import XCTest

/// The recorder's waits decide on the reports held once the main queue has been served, not on
/// a clock that keeps running while the main queue is held.
final class FailureReportRecorderTests: XCTestCase {
    /// Holds the main queue for `seconds` and then queues a report, in that order, so the report
    /// is recorded only after the hold. Returns at once; the hold starts when the caller suspends.
    @MainActor
    private func holdTheMainQueueThenReport(
        _ error: DMVariableBlurError,
        into recorder: FailureReportRecorder,
        for seconds: TimeInterval
    ) {
        DispatchQueue.main.async { Thread.sleep(forTimeInterval: seconds) }
        Task { @MainActor in recorder.record(error) }
    }

    @MainActor
    func test_waitForReports_mainQueueHeldLongerThanTheTimeout_countsTheReportQueuedBeforeTheHold() async {
        let recorder = makeSUT()
        holdTheMainQueueThenReport(.effectUnavailable, into: recorder, for: 0.6)

        await recorder.waitForReports(count: 1, timeout: 0.2)

        XCTAssertEqual(recorder.reports, [.effectUnavailable])
    }

    @MainActor
    func test_waitForReports_noReportComes_failsAfterTheTimeout() async {
        let recorder = makeSUT()
        expectFailure("a missing report is a failure", containing: "0 of 1 reports arrived")

        await recorder.waitForReports(count: 1, timeout: 0.2)

        XCTAssertEqual(recorder.reports, [], "the guard does not invent a report")
    }

    @MainActor
    func test_waitForReports_taskIsCancelled_failsInsteadOfSpinning() async {
        let recorder = makeSUT()
        expectFailure("a cancelled wait is a failure", containing: "cancelled")
        let wait = Task { @MainActor in await recorder.waitForReports(count: 1, timeout: 2) }
        wait.cancel()

        await wait.value

        XCTAssertEqual(recorder.reports, [], "nothing was reported")
    }

    @MainActor
    func test_waitForNoReport_mainQueueHeldLongerThanTheInterval_seesTheReportQueuedBeforeTheHold() async {
        let recorder = makeSUT()
        expectFailure(
            "a report queued before the hold is a report within the interval",
            containing: "a report arrived within"
        )
        holdTheMainQueueThenReport(.effectUnavailable, into: recorder, for: 0.6)

        await recorder.waitForNoReport(within: 0.1)

        XCTAssertEqual(recorder.reports, [.effectUnavailable])
    }

    @MainActor
    func test_waitForNoReport_noReportComes_passes() async {
        let recorder = makeSUT()

        await recorder.waitForNoReport(within: 0.05)

        XCTAssertEqual(recorder.reports, [])
    }

    // MARK: - Helpers

    private func expectFailure(_ reason: String, containing fragment: String) {
        let options = XCTExpectedFailure.Options()
        options.issueMatcher = { $0.compactDescription.contains(fragment) }
        XCTExpectFailure(reason, options: options)
    }

    @MainActor
    private func makeSUT() -> FailureReportRecorder {
        FailureReportRecorder()
    }
}
