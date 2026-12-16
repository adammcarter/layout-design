import CoreBehaviour
import CoreGeometry
import CoreGraphics

/// The part of the canvas that shows a scene: its bounds with a margin all round.
public enum CanvasArea {
  /// The room left around a scene's bounds.
  public static let margin = 40.0

  /// The scene's bounds grown by the margin; a square of twice the margin when the scene
  /// is empty.
  public static func rect(around scene: DiagramScene) -> CGRect {
    guard let bounds = scene.bounds else {
      return CGRect(
        x: 0,
        y: 0,
        width: margin * 2,
        height: margin * 2,
      )
    }

    return bounds.cgRect.insetBy(dx: -margin, dy: -margin)
  }

  /// Where a rectangle of the scene lies in a view that shows the area from its top-left
  /// corner: the shift the painter makes.
  public static func viewRect(
    of rect: Rect,
    in scene: DiagramScene,
  ) -> CGRect {
    let area = self.rect(around: scene)
    return CGRect(
      x: rect.minX - area.minX,
      y: rect.minY - area.minY,
      width: rect.size.width,
      height: rect.size.height,
    )
  }

  /// The scene point under a point of a view that shows the area from its top-left corner:
  /// the shift the painter makes, undone.
  public static func scenePoint(
    at viewPoint: CGPoint,
    in scene: DiagramScene,
  ) -> Point {
    let area = rect(around: scene)
    return Point(
      x: viewPoint.x + area.minX,
      y: viewPoint.y + area.minY,
    )
  }
}
