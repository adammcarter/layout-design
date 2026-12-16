import CoreBehaviour
import CoreDiagram
import Foundation
import ImageIO

public extension ScenePicture {
  /// A PNG of the part of the scene round the items with the ids: the smallest rectangle
  /// holding each named shape's frame (a group's frame holds what it holds), note's card and
  /// connector's line, grown by the same margin as a whole picture, on the canvas colour.
  /// Whatever else falls inside that rectangle is drawn too, and the rest is cropped away;
  /// no mark is drawn. Nil when no item of the scene has one of the ids, when the scale is not
  /// a positive number, or when the picture cannot be made.
  static func png(
    of scene: DiagramScene,
    around items: Set<ItemIdentifier>,
    appearance: CanvasAppearance,
    scale: Double,
    pictures: [ItemIdentifier: FigurePicture] = [:],
  ) -> Data? {
    guard let part = part(of: scene, around: items) else {
      return nil
    }

    return png(of: part, appearance: appearance, scale: scale, pictures: pictures)
  }

  /// The width and height in points of a picture of the part of the scene round the items
  /// with the ids, known before it is drawn; nil when no item of the scene has one of the ids.
  static func pointSize(
    of scene: DiagramScene,
    around items: Set<ItemIdentifier>,
  ) -> (width: Double, height: Double)? {
    part(of: scene, around: items).map { part in
      pointSize(of: part)
    }
  }

  /// The scene cut to the rectangle round the items, or nil when none of them is in it.
  private static func part(
    of scene: DiagramScene,
    around items: Set<ItemIdentifier>,
  ) -> DiagramScene? {
    guard let focus = scene.selecting(items).selectionBounds else {
      return nil
    }

    var part = scene
    part.bounds = focus
    return part
  }

  /// The width and height of a PNG in pixels, or nil when the data is not a picture.
  static func pixelSize(ofPNG png: Data) -> (width: Int, height: Int)? {
    guard
      let source = CGImageSourceCreateWithData(png as CFData, nil),
      let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int
    else {
      return nil
    }

    return (width, height)
  }
}
