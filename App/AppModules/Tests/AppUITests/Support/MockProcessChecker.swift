@testable import AppUI

/// Processes as a test says: every one alive until the test names it gone.
@MainActor
final class MockProcessChecker: ProcessChecking {
  /// The process ids that have gone.
  var gone: Set<Int32> = []

  func isAlive(_ processIdentifier: Int32) -> Bool {
    !gone.contains(processIdentifier)
  }
}
