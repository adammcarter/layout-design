import Foundation

/// Asks the system to show a diagram file in its app, without bringing that app to the front.
protocol DiagramShowing: Sendable {
  func show(_ file: URL) async throws(DiagramShowingError)
}

/// Why a file could not be shown.
enum DiagramShowingError: Error, Equatable {
  /// The command that shows files could not be started; it carries the system's reason.
  case couldNotStart(String)

  /// The command ran and failed; it carries its exit status.
  case failed(status: Int32)
}
