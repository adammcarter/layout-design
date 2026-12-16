/// Says whether a process still exists.
protocol ProcessChecking: Sendable {
  /// Whether the process with the id exists.
  func isRunning(_ process: Int32) -> Bool
}
