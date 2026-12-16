import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGraphics

extension InsertItem {
  /// The colour the canvas draws a kind's icon in, in the appearance: the icon of a box of the
  /// kind as the scene lays it out, in the colour the painter takes for it. None for a group,
  /// which shows no icon, and for every item that is not a kind.
  func iconColor(in appearance: CanvasAppearance) -> CGColor? {
    guard
      case let .box(preset) = self,
      let shape = Self.made(preset),
      let diagram = try? Diagram(
        title: "",
        direction: .down,
        shapes: [shape],
        connectors: [],
        notes: [],
      ),
      let icon = DiagramScene(diagram: diagram, measurer: CoreTextMeasurer()).shapes.first?.icon
    else {
      return nil
    }

    return ScenePainter(appearance: appearance).color(of: icon)
  }
}
