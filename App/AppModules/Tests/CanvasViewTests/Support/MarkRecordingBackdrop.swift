import AppKit
@testable import CanvasView

/// A grid backdrop that records what is marked for drawing: the whole of it, or rectangles.
final class MarkRecordingBackdrop: GridBackdropView {
  /// The rectangles marked for drawing since `takeMarked()`, in the view's own points.
  private(set) var marked: [CGRect] = []

  /// Whether the whole view has been marked for drawing since `takeMarked()`.
  private(set) var isWholeMarked = false

  override var needsDisplay: Bool {
    didSet {
      if needsDisplay {
        isWholeMarked = true
      }
    }
  }

  override func setNeedsDisplay(_ invalidRect: NSRect) {
    marked.append(invalidRect)
    super.setNeedsDisplay(invalidRect)
  }

  /// What has been marked since last asked, and forgets it.
  func takeMarked() -> (isWhole: Bool, rects: [CGRect]) {
    defer {
      marked = []
      isWholeMarked = false
    }

    return (isWholeMarked, marked)
  }
}
