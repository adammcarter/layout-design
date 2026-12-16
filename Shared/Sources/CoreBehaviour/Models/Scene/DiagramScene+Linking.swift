import CoreDiagram
import CoreGeometry

public extension DiagramScene {
  /// The scene with the arrow being drawn shown, or with none when it is nil. Nothing moves:
  /// the bounds stay, even when the line reaches past them.
  func showing(link: SceneLink?) -> DiagramScene {
    var scene = self
    scene.link = link
    return scene
  }
}

extension DiagramScene {
  /// The dot of the selection: just outside the side of the one shape selected that the
  /// diagram flows towards, on the middle of that side of its frame, when the selection is
  /// only it; else none.
  func linkDot(for selection: Set<ItemIdentifier>) -> SceneLinkDot? {
    guard
      selection.count == 1,
      let selected = selection.first,
      let shape = shapes.first(where: { $0.id == selected })
    else {
      return nil
    }

    let frame = shape.frame
    switch direction {
    case .right:
      return SceneLinkDot(
        shape: shape.id,
        anchor: Point(x: frame.maxX, y: frame.center.y),
        side: .right,
      )
    case .down:
      return SceneLinkDot(
        shape: shape.id,
        anchor: Point(x: frame.center.x, y: frame.maxY),
        side: .bottom,
      )
    }
  }

  /// The shape an arrow from the source would end at with the pointer at the point: the
  /// topmost shape under it, looking through notes' cards and connectors, a shape that is not
  /// a frame before a frame and an inner frame before an outer one; none on empty canvas, or
  /// when that shape is the source.
  func linkTarget(
    at point: Point,
    from source: ItemIdentifier,
  ) -> ItemIdentifier? {
    let isUnder = { (shape: SceneShape) in
      ShapeOutline(form: shape.form, frame: shape.frame).contains(point)
    }
    let box = shapes.last { shape in
      shape.form != .frame && isUnder(shape)
    }
    let topmost = box ?? shapes.last { shape in
      shape.form == .frame && isUnder(shape)
    }
    guard let topmost, topmost.id != source else {
      return nil
    }

    return topmost.id
  }
}
