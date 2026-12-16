import Foundation
@testable import AgentMCP

/// Records every file it is asked to show, and fails with the error it was given, if any. No
/// app is ever opened.
actor MockDiagramShower: DiagramShowing {
  private(set) var shown: [URL] = []
  private let failure: DiagramShowingError?

  init(failure: DiagramShowingError? = nil) {
    self.failure = failure
  }

  func show(_ file: URL) async throws(DiagramShowingError) {
    shown.append(file)
    if let failure {
      throw failure
    }
  }
}
