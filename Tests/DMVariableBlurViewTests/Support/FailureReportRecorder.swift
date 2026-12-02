import DMVariableBlurView
import XCTest

/// The failure handler of a test. It records the reports and lets a test wait for them without
/// a fixed delay: the library hands a report over in a later turn of the main actor, and the
/// wait ends when that turn has come, not after a guessed time.
@MainActor
final class FailureReportRecorder {
    private(set) var reports: [DMVariableBlurError] = []

    func record(_ error: DMVariableBlurError) {
        reports.append(error)
    }

    /// Waits until the recorder holds `count` reports, in total, and fails the test when it
    /// holds more once the wait is over. The verdict is the number of reports counted on the
    /// main actor after the main queue has been served, never a clock that kept running while
    /// the queue was held: a report that was queued before a long hold counts. `timeout` only
    /// ends the wait of a report that does not come.
    func waitForReports(
        count: Int,
        timeout: TimeInterval = 5,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(timeout))
        while reports.count < count, clock.now < deadline {
            guard await pause(for: .milliseconds(5), file: file, line: line) else { return }
        }

        XCTAssertTrue(
            reports.count >= count,
            "\(reports.count) of \(count) reports arrived in \(timeout) s",
            file: file,
            line: line
        )
        XCTAssertLessThanOrEqual(
            reports.count,
            count,
            "more reports than the \(count) expected: \(reports)",
            file: file,
            line: line
        )
    }

    /// Fails when a new report is held once `interval` has passed on the main actor: reports
    /// held when the call starts do not count. For a contract of absence only: it always costs
    /// the whole interval. The reports are counted after the sleep, so a report queued before a
    /// long hold of the main queue is seen.
    func waitForNoReport(
        within interval: TimeInterval = 0.1,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async {
        let heldAtStart = reports.count
        guard await pause(for: .seconds(interval), file: file, line: line) else { return }

        XCTAssertEqual(
            reports.count,
            heldAtStart,
            "a report arrived within \(interval) s: \(reports.dropFirst(heldAtStart))",
            file: file,
            line: line
        )
    }

    /// Returns `false`, after failing the test, when the wait is cancelled: a cancelled
    /// wait must not turn into a loop that never suspends.
    private func pause(for duration: Duration, file: StaticString, line: UInt) async -> Bool {
        do {
            try await Task.sleep(for: duration)
            return true
        } catch {
            XCTFail("the wait was cancelled with \(reports.count) reports held", file: file, line: line)
            return false
        }
    }
}
