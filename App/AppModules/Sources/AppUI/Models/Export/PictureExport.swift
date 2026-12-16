import CanvasRender
import CoreBehaviour
import CoreDiagram
import Foundation

/// The picture of a whole diagram that File ▸ Export as PNG… saves: drawn by the canvas's own
/// painter on the canvas colour, with `ScenePicture`'s margin round it, at `pixelsPerPoint`, or
/// smaller when that would make a side longer than `longestSide`. Nothing selected or marked is
/// in it.
enum PictureExport {
  /// Pixels to a point when the picture fits.
  static let pixelsPerPoint = 2.0

  /// The most pixels a picture may have on either side.
  static let longestSide = 8192

  /// The name a document never saved is offered under.
  static let untitledName = "Untitled"

  /// The extension of the diagram files, left off the picture's name.
  private static let diagramExtension = ".diagram"

  /// The picture's file name for a document of the name, with or without its `.diagram`
  /// extension: the name with `.png`, or "Untitled.png" for a document never saved.
  static func fileName(forDocumentNamed name: String?) -> String {
    var base = name ?? ""
    if base.hasSuffix(diagramExtension) {
      base.removeLast(diagramExtension.count)
    }
    return (base.isEmpty ? untitledName : base) + ".png"
  }

  /// Pixels to a point for a picture of this many points: `pixelsPerPoint` when both sides fit
  /// within `longestSide` pixels at it, else the scale at which the longer side is exactly
  /// `longestSide` pixels. Nil when the size is not a positive width and height.
  static func scale(
    width: Double,
    height: Double,
  ) -> Double? {
    guard width.isFinite, height.isFinite, width > 0, height > 0 else {
      return nil
    }

    let long = max(width, height)
    let limit = Double(longestSide)
    guard long * pixelsPerPoint > limit else {
      return pixelsPerPoint
    }

    // limit / long can land a hair high, and the picture rounds its pixels up.
    var scale = limit / long
    while ScenePicture.pixelCount(ofPoints: long, scale: scale) > longestSide {
      scale = scale.nextDown
    }
    return scale
  }

  /// The width and height in pixels of a picture of this many points, at `scale(width:height:)`.
  static func pixelSize(
    width: Double,
    height: Double,
  ) -> (width: Int, height: Int)? {
    guard let scale = scale(width: width, height: height) else {
      return nil
    }

    return (
      ScenePicture.pixelCount(ofPoints: width, scale: scale),
      ScenePicture.pixelCount(ofPoints: height, scale: scale),
    )
  }

  /// Whether the diagram has anything to draw: a shape, a note or a figure.
  static func hasContent(_ diagram: Diagram) -> Bool {
    !diagram.shapes.isEmpty || !diagram.notes.isEmpty || !diagram.figures.isEmpty
  }

  /// The PNG of the whole scene in the appearance, each figure with its picture, at
  /// `scale(width:height:)`. Nil when the scene has nothing in it or the picture cannot be made.
  static func png(
    of scene: DiagramScene,
    appearance: CanvasAppearance,
    pictures: [ItemIdentifier: FigurePicture] = [:],
  ) -> Data? {
    guard scene.bounds != nil else {
      return nil
    }

    let points = ScenePicture.pointSize(of: scene)
    guard let scale = scale(width: points.width, height: points.height) else {
      return nil
    }

    return ScenePicture.png(of: scene, appearance: appearance, scale: scale, pictures: pictures)
  }
}
