import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGraphics

/// Makes pictures of the canvas with `ScenePicture`, the one way a scene is painted into a
/// picture.
struct ScenePictureMaker: ScenePictureMaking {
  func picture(
    of scene: DiagramScene,
    in rect: CGRect,
    scale: Double,
    painter: ScenePainter,
    pictures: [ItemIdentifier: FigurePicture],
  ) -> CGImage? {
    ScenePicture.image(of: scene, in: rect, scale: scale, painter: painter, pictures: pictures)
  }
}
