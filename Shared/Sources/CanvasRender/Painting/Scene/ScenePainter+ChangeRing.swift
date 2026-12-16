import CoreBehaviour
import CoreDiagram
import CoreGraphics

extension ScenePainter {
  /// How far the ring round an item whose content a change changed stands clear of its outline,
  /// in points on screen: past the ring round a selected item.
  static let changeRingGap = 5.5

  /// How thick the ring round an item whose content changed is, in points on screen.
  static let changeRingWidth = 1.5

  /// How much further out each next ring round the same item stands, in points on screen, so
  /// two agents' rings on one item both show.
  static let ringLaneStep = 3.5

  /// Where a change ring runs round an item, in the scene's units: the frame its line follows,
  /// that line's corner radius and its width.
  package struct RingGeometry: Equatable, Sendable {
    package let frame: CGRect
    package let cornerRadius: Double
    package let width: Double
  }

  /// The change ring round an item of the form, frame and corner radius at the zoom: its line
  /// following the item's outline, the gap and the width both the same on screen at any zoom,
  /// each lane after the first standing further out. Every mark round a changed item, grey or
  /// in an agent's colour, runs here.
  package static func ringGeometry(
    form: ShapeForm,
    frame: CGRect,
    cornerRadius: Double,
    zoom: Double,
    lane: Int = 0,
  ) -> RingGeometry {
    let width = changeRingWidth / zoom
    let reach = (changeRingGap + Double(lane) * ringLaneStep) / zoom + width / 2
    return RingGeometry(
      frame: ringFrame(of: form, frame: frame, reach: reach),
      cornerRadius: cornerRadius + reach,
      width: width,
    )
  }

  /// The ring round each shape, note and card the looks give one, at its opacity, in the
  /// canvas's neutral grey, with no fill.
  func paintChangeRings(
    of scene: DiagramScene,
    rings: [ItemIdentifier: Double],
    in context: CGContext,
  ) {
    guard !rings.isEmpty else {
      return
    }

    for shape in scene.shapes {
      paintChangeRing(
        rings[shape.id],
        form: shape.form,
        frame: shape.frame.cgRect,
        cornerRadius: shape.cornerRadius,
        in: context,
      )
    }
    for figure in scene.figures {
      paintChangeRing(
        rings[figure.id],
        form: .rectangle,
        frame: figure.frame.cgRect,
        cornerRadius: Self.figureCornerRadius,
        in: context,
      )
    }
    for note in scene.notes {
      paintChangeRing(
        rings[note.id],
        form: .rectangle,
        frame: note.frame.cgRect,
        cornerRadius: Self.noteCornerRadius,
        in: context,
      )
    }
  }

  /// Strokes the ring of the geometry round an item of the form, in the colour at the opacity.
  func strokeRing(
    _ ring: RingGeometry,
    form: ShapeForm,
    color: CGColor,
    opacity: Double,
    in context: CGContext,
  ) {
    guard opacity > 0 else {
      return
    }

    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.setAlpha(opacity)
    context.addPath(Self.path(of: form, in: ring.frame, cornerRadius: ring.cornerRadius))
    context.setStrokeColor(color)
    context.setLineWidth(ring.width)
    context.strokePath()
  }

  private func paintChangeRing(
    _ opacity: Double?,
    form: ShapeForm,
    frame: CGRect,
    cornerRadius: Double,
    in context: CGContext,
  ) {
    guard let opacity else {
      return
    }

    strokeRing(
      Self.ringGeometry(form: form, frame: frame, cornerRadius: cornerRadius, zoom: zoom),
      form: form,
      color: palette.changeRing,
      opacity: opacity,
      in: context,
    )
  }
}
