import CoreBehaviour
import CoreDiagram
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// A picture of a scene, painted by `ScenePainter`.
public enum ScenePicture {
  /// A PNG of the whole scene on the canvas colour, with a margin of 40 points round its
  /// bounds; an empty scene gives a small blank picture. A selected shape shows no ring,
  /// handles or dot, and no selection box, guide or arrow being drawn is shown; a text being
  /// edited in place is drawn as it is saved. Nil
  /// when the scale is not a positive number or the picture cannot be made.
  public static func png(
    of scene: DiagramScene,
    appearance: CanvasAppearance,
    scale: Double,
    pictures: [ItemIdentifier: FigurePicture] = [:],
  ) -> Data? {
    guard scale.isFinite, scale > 0 else {
      return nil
    }

    let shown = scene.selecting([]).showing(selectionBox: nil).showing(guides: [])
      .showing(link: nil).showing(textEditor: nil)
    guard
      let image = image(
        of: shown,
        in: CanvasArea.rect(around: scene),
        scale: scale,
        painter: ScenePainter(appearance: appearance),
        pictures: pictures,
      )
    else {
      return nil
    }

    return pngData(of: image)
  }

  /// The width and height in points of a picture of the whole scene: its bounds plus the
  /// margin, known before it is drawn.
  public static func pointSize(of scene: DiagramScene) -> (width: Double, height: Double) {
    let area = CanvasArea.rect(around: scene)
    return (area.width, area.height)
  }

  /// The pixels a picture's side of so many points has at the scale: rounded up, so nothing
  /// drawn is cut off.
  public static func pixelCount(
    ofPoints points: Double,
    scale: Double,
  ) -> Int {
    Int((points * scale).rounded(.up))
  }

  private static func pngData(of image: CGImage) -> Data? {
    let data = NSMutableData()
    guard
      let destination = CGImageDestinationCreateWithData(
        data,
        UTType.png.identifier as CFString,
        1,
        nil,
      )
    else {
      return nil
    }

    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else {
      return nil
    }

    return data as Data
  }
}
