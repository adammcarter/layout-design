import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGraphics
@testable import CanvasView

/// Counts the pictures a redraw asks for, and the scales, making each as the app does.
final class CountingPictureMaker: ScenePictureMaking {
  private(set) var scales: [Double] = []

  func picture(
    of scene: DiagramScene,
    in rect: CGRect,
    scale: Double,
    painter: ScenePainter,
    pictures: [ItemIdentifier: FigurePicture],
  ) -> CGImage? {
    scales.append(scale)
    return ScenePictureMaker()
      .picture(of: scene, in: rect, scale: scale, painter: painter, pictures: pictures)
  }
}
