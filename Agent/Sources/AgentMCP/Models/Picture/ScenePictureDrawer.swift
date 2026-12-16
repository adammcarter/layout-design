import CanvasRender
import CoreDiagram
import DiagramPictures

/// Draws a diagram with the shared picture maker (`DiagramPicturer`): as the app lays it out,
/// with the app's own painter, always in the light appearance, at the scale it is given. Each
/// Mermaid block's PDF is parsed once per picture, where it is painted.
struct ScenePictureDrawer: DiagramPicturing {
  private let picturer = DiagramPicturer()

  func pointSize(
    of diagram: Diagram,
    focus: Set<ItemIdentifier>?,
  ) -> (width: Double, height: Double)? {
    picturer.pointSize(of: diagram, focus: focus)
  }

  func picture(
    of diagram: Diagram,
    focus: Set<ItemIdentifier>?,
    scale: Double,
    pictures: [ItemIdentifier: BlockPicture],
  ) -> DiagramPicture? {
    picturer.png(
      of: diagram,
      focus: focus,
      scale: scale,
      pictures: pictures.mapValues(Self.figurePicture),
    ).map { drawn in
      DiagramPicture(png: drawn.png, width: drawn.width, height: drawn.height)
    }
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
