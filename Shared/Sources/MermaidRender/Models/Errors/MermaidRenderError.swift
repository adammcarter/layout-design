import Foundation

/// Why a Mermaid text did not become a picture.
public enum MermaidRenderError: Error, Equatable, Sendable {
  /// The text is empty or only spaces.
  case blank
  /// The text is longer than the renderer accepts.
  case tooLong(limit: Int)
  /// Mermaid cannot draw the text; `message` is Mermaid's own, or says why the renderer
  /// refused the text before Mermaid saw it.
  case cannotDraw(message: String)
  /// The bundled Mermaid library is not where the program looks for it.
  case libraryMissing
  /// The drawing did not finish before the deadline.
  case timedOut
  /// The web view that draws the text did not start or stopped working.
  case webViewFailed(reason: String)
  /// The picture Mermaid drew is wider or taller than the renderer accepts, or its PDF is
  /// larger, or its size is not a number.
  case tooLarge
  /// The caller stopped waiting before the drawing finished.
  case cancelled
  /// Drawing is paused for a few minutes because several texts in a row took too long to
  /// draw. It says nothing about this text, so the answer is not kept.
  case paused
}

extension MermaidRenderError: LocalizedError {
  /// A plain sentence that says what went wrong.
  public var errorDescription: String? {
    switch self {
    case .blank:
      "The Mermaid text is empty."
    case let .tooLong(limit):
      "The Mermaid text is longer than \(limit) characters."
    case let .cannotDraw(message):
      "Mermaid cannot draw this text: \(message)"
    case .libraryMissing:
      "The Mermaid library is missing from this installation."
    case .timedOut:
      "Mermaid took too long to draw this text."
    case let .webViewFailed(reason):
      "The web view that draws Mermaid did not work: \(reason)"
    case .tooLarge:
      "Mermaid drew a picture too large to show."
    case .cancelled:
      "The drawing was stopped before it finished."
    case .paused:
      "Mermaid drawing is paused for a few minutes because several texts in a row took too long."
    }
  }
}
