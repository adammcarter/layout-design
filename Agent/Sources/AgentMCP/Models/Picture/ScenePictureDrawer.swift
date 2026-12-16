import CanvasRender
import CoreBehaviour
import CoreDiagram

/// Draws a diagram as the app lays it out, with the app's own painter: always in the light
/// appearance, so a picture never depends on the Mac's, at the scale it is given. Each Mermaid
/// block's PDF is parsed once per picture, where it is painted.
struct ScenePictureDrawer: DiagramPicturing {
  func pointSize(
    of diagram: Diagram,
    focus: Set<ItemIdentifier>?,
  ) -> (width: Double, height: Double)? {
    let scene = Self.scene(of: diagram)
    return if let focus {
      ScenePicture.pointSize(of: scene, around: focus)
    } else {
      ScenePicture.pointSize(of: scene)
    }
  }

  func picture(
    of diagram: Diagram,
    focus: Set<ItemIdentifier>?,
    scale: Double,
    pictures: [ItemIdentifier: BlockPicture],
  ) -> DiagramPicture? {
    let scene = Self.scene(of: diagram)
    let painted = pictures.mapValues(Self.figurePicture)
    let drawn = if let focus {
      ScenePicture.png(
        of: scene,
        around: focus,
        appearance: .light,
        scale: scale,
        pictures: painted,
      )
    } else {
      ScenePicture.png(of: scene, appearance: .light, scale: scale, pictures: painted)
    }
    guard let png = drawn, let size = ScenePicture.pixelSize(ofPNG: png) else {
      return nil
    }

    return DiagramPicture(png: png, width: size.width, height: size.height)
  }

  private static func scene(of diagram: Diagram) -> DiagramScene {
    DiagramScene(diagram: diagram, measurer: CoreTextMeasurer())
  }

  private static func figurePicture(_ picture: BlockPicture) -> FigurePicture {
    switch picture {
    case let .drawn(pdf):
      .drawn(pdf)
    case let .failed(message):
      .failed(message)
    }
  }
}
