import DMVariableBlurView
import XCTest

/// The failure handler of a test. It records the reports and lets a test wait for them without
/// a fixed delay: the library hands a report over in a later turn of the main actor, and the
/// wait ends when that turn has come, not after a guessed time.
@MainActor
final class FailureReportRecorder {
    /// Where a failed wait goes: the message and the file and line of the call that waited.
    typealias FailureSink = @MainActor (_ message: String, _ file: StaticString, _ line: UInt) -> Void

    private(set) var reports: [DMVariableBlurError] = []
    private let fail: FailureSink

    /// `fail` receives every failure of a wait. It fails the running test unless a test of the
    /// recorder itself wants to read the failures.
    init(fail: @escaping FailureSink = { message, file, line in XCTFail(message, file: file, line: line) }) {
        self.fail = fail
    }

    func record(_ error: DMVariableBlurError) {
        reports.append(error)
    }

    /// Waits until the recorder holds `count` reports, in total, and fails when it holds more
    /// once the wait is over. The verdict is the number of reports counted on the main actor
    /// after the main queue has been served, never a clock that kept running while the queue
    /// was held: a report that was queued before a long hold counts. `timeout` only ends the
    /// wait of a report that does not come.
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

        if reports.count < count {
            fail("\(reports.count) of \(count) reports arrived in \(timeout) s", file, line)
        } else if reports.count > count {
            fail("more reports than the \(count) expected: \(reports)", file, line)
        }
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

        if reports.count != heldAtStart {
            fail("a report arrived within \(interval) s: \(Array(reports.dropFirst(heldAtStart)))", file, line)
        }
    }

    /// Returns `false`, after failing, when the wait is cancelled: a cancelled wait must not
    /// turn into a loop that never suspends.
    private func pause(for duration: Duration, file: StaticString, line: UInt) async -> Bool {
        do {
            try await Task.sleep(for: duration)
            return true
        } catch {
            fail("the wait was cancelled with \(reports.count) reports held", file, line)
            return false
        }
    }
}
