import CoreDiagram
import CoreGeometry

public extension DiagramScene {
  /// The topmost item under the point. A note's card lies over everything, and a later card over an
  /// earlier one; then a figure's card, a later one over an earlier one; then a connector's label;
  /// then a shape that is not a frame; then a connector's line, hit within the reach of any of its
  /// stretches; then a frame, an inner frame over an outer one. An ellipse and a diamond are hit
  /// only inside their outline, and a later connector over an earlier one. The reach is in the
  /// scene's units, so the caller works it out from a distance on screen; with none, a line is hit
  /// only exactly on it. Nil on empty canvas.
  func item(
    at point: Point,
    reach: Double = 0,
  ) -> ItemIdentifier? {
    let card = notes.last { note in
      note.frame.contains(point)
    }
    let figure = figures.last { figure in
      figure.frame.contains(point)
    }
    let label = connectors.last { connector in
      connector.label?.frame.contains(point) ?? false
    }
    let box = shapes.last { shape in
      shape.form != .frame && ShapeOutline(form: shape.form, frame: shape.frame).contains(point)
    }
    if let topmost = card?.id ?? figure?.id ?? label?.id ?? box?.id {
      return topmost
    }

    let line = connectors.last { connector in
      Self.isLine(of: connector, within: reach, of: point)
    }
    return line?.id ?? shapes.last { shape in
      shape.form == .frame && ShapeOutline(form: shape.form, frame: shape.frame).contains(point)
    }?.id
  }

  /// The scene with the given shapes, connectors, notes and figures marked selected and every other
  /// one unmarked, and the handles and the dot of the selection shown: eight handles round the one
  /// shape selected when it is the whole selection and can be resized, else none; and the dot just
  /// outside the side of the one shape selected that the diagram flows towards, when it is the
  /// whole selection, else none. An identifier the scene has nothing for marks nothing, and nothing
  /// moves: the bounds stay.
  func selecting(_ selection: Set<ItemIdentifier>) -> DiagramScene {
    var scene = self
    for index in scene.shapes.indices {
      scene.shapes[index].isSelected = selection.contains(scene.shapes[index].id)
    }
    for index in scene.connectors.indices {
      scene.connectors[index].isSelected = selection.contains(scene.connectors[index].id)
    }
    for index in scene.notes.indices {
      scene.notes[index].isSelected = selection.contains(scene.notes[index].id)
    }
    for index in scene.figures.indices {
      scene.figures[index].isSelected = selection.contains(scene.figures[index].id)
    }
    scene.handles = handles(for: selection)
    scene.linkDot = linkDot(for: selection)
    return scene
  }

  /// Whether some stretch of the connector's line passes within the reach of the point.
  private static func isLine(
    of connector: SceneConnector,
    within reach: Double,
    of point: Point,
  ) -> Bool {
    zip(connector.points, connector.points.dropFirst()).contains { start, end in
      let across = end.x - start.x
      let down = end.y - start.y
      let lengthSquared = across * across + down * down
      let along = (point.x - start.x) * across + (point.y - start.y) * down
      let share = lengthSquared > 0 ? min(max(along / lengthSquared, 0), 1) : 0
      let offX = start.x + share * across - point.x
      let offY = start.y + share * down - point.y
      return offX * offX + offY * offY <= reach * reach
    }
  }
}
