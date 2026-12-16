@testable import CanvasView

/// A drawing view that counts how often it is asked to draw again.
final class MockSceneDrawingView: SceneDrawingView {
  private(set) var timesAskedToDrawAgain = 0

  override func drawAgain() {
    timesAskedToDrawAgain += 1
    super.drawAgain()
  }
}
