import CoreBehaviour
import CoreDiagram
import CoreGraphics

extension ScenePainter {
  /// How far the ring stands clear of a selected shape or card, in points on screen.
  static let selectionGap = 3.0

  /// How thick the ring round a selected shape or card is, in points on screen.
  static let selectionWidth = 2.0

  /// The ring round a selected shape: the shape's own form, outside it, the gap and the
  /// width both the same on screen at any zoom.
  func paintSelection(
    of shape: SceneShape,
    in context: CGContext,
  ) {
    paintRing(
      form: shape.form,
      frame: shape.frame.cgRect,
      cornerRadius: shape.cornerRadius,
      in: context,
    )
  }

  /// The ring round a selected note's card, by the same rules as a shape's.
  func paintSelection(
    of note: SceneNote,
    in context: CGContext,
  ) {
    paintRing(
      form: .rectangle,
      frame: note.frame.cgRect,
      cornerRadius: Self.noteCornerRadius,
      in: context,
    )
  }

  /// The ring round a selected connector's label pill, by the same rules as a shape's; none
  /// when it has no label.
  func paintSelection(
    of connector: SceneConnector,
    in context: CGContext,
  ) {
    guard let label = connector.label else {
      return
    }

    paintRing(
      form: .rectangle,
      frame: label.frame.cgRect,
      cornerRadius: label.cornerRadius,
      in: context,
    )
  }

  func paintRing(
    form: ShapeForm,
    frame: CGRect,
    cornerRadius: Double,
    in context: CGContext,
  ) {
    let width = Self.selectionWidth / zoom
    let reach = Self.selectionGap / zoom + width / 2

    context.saveGState()
    context.addPath(
      Self.path(
        of: form,
        in: Self.ringFrame(of: form, frame: frame, reach: reach),
        cornerRadius: cornerRadius + reach,
      ),
    )
    context.setStrokeColor(accent ?? palette.selection)
    context.setLineWidth(width)
    context.strokePath()
    context.restoreGState()
  }

  /// The frame the ring's line runs round, so that it stands the reach clear of the outline's
  /// sides: grown by the reach, or for a diamond by as much as moves its slanted sides out
  /// by the reach.
  static func ringFrame(
    of form: ShapeForm,
    frame: CGRect,
    reach: Double,
  ) -> CGRect {
    let halfWidth = frame.width / 2
    let halfHeight = frame.height / 2
    guard form == .diamond, halfWidth > 0, halfHeight > 0 else {
      return frame.insetBy(dx: -reach, dy: -reach)
    }

    let side = (halfWidth * halfWidth + halfHeight * halfHeight).squareRoot()
    let share = reach * side / (halfWidth * halfHeight)
    return frame.insetBy(dx: -halfWidth * share, dy: -halfHeight * share)
  }
}
