import CanvasRender
import CoreBehaviour
import CoreDiagram
@testable import CanvasView

extension CanvasScrollView {
  /// Hands the canvas the scene of the diagram after, in one update with the change from
  /// outside, under the number, that made it from the diagram before, as the window does. The
  /// scene handed over.
  @discardableResult
  func land(
    from before: Diagram,
    to after: Diagram,
    number: Int,
  ) -> DiagramScene {
    let scene = DiagramScene(diagram: after, measurer: CoreTextMeasurer())
    show(scene, change: OutsideChange(number: number, from: before, to: after))
    return scene
  }
}
