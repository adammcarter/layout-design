import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGraphics

/// Draws a diagram as the app lays it out, with the app's own painter, always in the light
/// appearance, so a picture never depends on the Mac's. The one picture maker for the agent's
/// get_picture and for Quick Look's preview and thumbnail. Each figure's card shows the picture
/// handed in by its id, or none.
public struct DiagramPicturer: Sendable {
  /// A picturer for the light appearance.
  public init() {}

  /// The width and height in points of a picture of the whole diagram, or of the part round the
  /// items in the focus, known before it is drawn; nil when no item has one of the focus's ids.
  public func pointSize(
    of diagram: Diagram,
    focus: Set<ItemIdentifier>? = nil,
  ) -> (width: Double, height: Double)? {
    let scene = Self.scene(of: diagram)
    return if let focus {
      ScenePicture.pointSize(of: scene, around: focus)
    } else {
      ScenePicture.pointSize(of: scene)
    }
  }

  /// A PNG of the whole diagram, or of the part round the items in the focus, at so many pixels
  /// to a point; nil when the scale is not a positive number, no item has one of the focus's
  /// ids, or the picture cannot be made.
  public func png(
    of diagram: Diagram,
    focus: Set<ItemIdentifier>? = nil,
    scale: Double,
    pictures: [ItemIdentifier: FigurePicture] = [:],
  ) -> DrawnPicture? {
    let scene = Self.scene(of: diagram)
    let drawn = if let focus {
      ScenePicture.png(
        of: scene,
        around: focus,
        appearance: .light,
        scale: scale,
        pictures: pictures,
      )
    } else {
      ScenePicture.png(of: scene, appearance: .light, scale: scale, pictures: pictures)
    }
    guard let png = drawn, let size = ScenePicture.pixelSize(ofPNG: png) else {
      return nil
    }

    return DrawnPicture(png: png, width: size.width, height: size.height)
  }

  /// A picture of the whole diagram at the largest scale, up to `finest` pixels to a point, at
  /// which it fits inside the size in pixels, its shape kept; nil when the size has no room, or
  /// the picture cannot be made.
  public func image(
    of diagram: Diagram,
    fitting size: CGSize,
    finest: Double,
    pictures: [ItemIdentifier: FigurePicture] = [:],
  ) -> CGImage? {
    let scene = Self.scene(of: diagram)
    let area = CanvasArea.rect(around: scene)
    guard
      let scale = Self.scale(
        fitting: (area.width, area.height),
        within: size,
        finest: finest,
      )
    else {
      return nil
    }

    return ScenePicture.image(
      of: scene,
      in: area,
      scale: scale,
      painter: ScenePainter(appearance: .light),
      pictures: pictures,
    )
  }

  /// The pixels to a point at which a picture of so many points fits inside the size in pixels,
  /// at most `finest`; nil when either has no positive, finite room.
  public static func scale(
    fitting points: (width: Double, height: Double),
    within size: CGSize,
    finest: Double,
  ) -> Double? {
    let room = (
      width: Double(size.width).rounded(.down),
      height: Double(size.height).rounded(.down),
    )
    guard
      points.width.isFinite, points.height.isFinite, points.width > 0, points.height > 0,
      room.width.isFinite, room.height.isFinite, room.width >= 1, room.height >= 1, finest > 0
    else {
      return nil
    }

    var scale = min(finest, room.width / points.width, room.height / points.height)
    // The picture rounds its pixels up, so the division can land a pixel over.
    while
      ScenePicture.pixelCount(ofPoints: points.width, scale: scale) > Int(room.width)
      || ScenePicture.pixelCount(ofPoints: points.height, scale: scale) > Int(room.height)
    {
      scale = scale.nextDown
    }
    return scale > 0 ? scale : nil
  }

  private static func scene(of diagram: Diagram) -> DiagramScene {
    DiagramScene(diagram: diagram, measurer: CoreTextMeasurer())
  }
}
