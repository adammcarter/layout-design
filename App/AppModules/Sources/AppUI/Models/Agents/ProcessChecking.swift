/// Tells whether a process is still running.
@MainActor
protocol ProcessChecking {
  /// Whether the process is running.
  func isAlive(_ processIdentifier: Int32) -> Bool
}
