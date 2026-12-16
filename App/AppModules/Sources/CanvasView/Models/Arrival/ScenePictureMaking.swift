import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGraphics

/// Makes a picture of part of the canvas, as painting the canvas live shows it there; a redraw
/// asks for its two pictures through one, so a test can count them.
@MainActor
protocol ScenePictureMaking {
  /// A picture of the part of the canvas in the rectangle, in the scene's own points, at the
  /// scale, painted by the painter with the figures' pictures; nil when none can be made.
  func picture(
    of scene: DiagramScene,
    in rect: CGRect,
    scale: Double,
    painter: ScenePainter,
    pictures: [ItemIdentifier: FigurePicture],
  ) -> CGImage?
}
