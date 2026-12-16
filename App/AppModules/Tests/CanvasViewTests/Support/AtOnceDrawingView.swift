import AppKit
@testable import CanvasView

/// A drawing view that draws at once whenever its canvas waits for a motion's start to be drawn,
/// as the screen's next frame would, so a stage plays motions as the window does with no frames
/// to wait for. It keeps what has been marked for drawing since a test last asked: the whole
/// view, or the rectangles marked.
final class AtOnceDrawingView: SceneDrawingView {
  private var isDrawingAtOnce = false

  /// The rectangles marked for drawing since `takeMarked()`, in the view's own points.
  private(set) var marked: [CGRect] = []

  /// Whether the whole view has been marked for drawing since `takeMarked()`.
  private(set) var isWholeMarked = false

  override var needsDisplay: Bool {
    didSet {
      if needsDisplay {
        isWholeMarked = true
      }
      let canvas = enclosingScrollView as? CanvasScrollView
      guard needsDisplay, !isDrawingAtOnce, canvas?.arrival?.phase == .awaitingFirstDraw else {
        return
      }

      isDrawingAtOnce = true
      drawFrame()
      isDrawingAtOnce = false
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
