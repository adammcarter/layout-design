import CoreDiagram
import CoreGeometry

public extension DiagramScene {
  /// The scene with the selection box shown, or with none when it is nil. Nothing moves: the
  /// bounds stay, even when the box reaches past them.
  func showing(selectionBox: Rect?) -> DiagramScene {
    var scene = self
    scene.selectionBox = selectionBox
    return scene
  }
}

extension DiagramScene {
  /// What a selection box over the rectangle takes: every shape that is not a frame, every note's
  /// card and every figure's card that the rectangle overlaps even in part; every frame it covers
  /// entirely; and every connector whose every point and label pill it covers.
  func items(touchedBy rect: Rect) -> Set<ItemIdentifier> {
    let boxes = shapes.filter { shape in
      shape.form == .frame ? Self.covers(rect, shape.frame) : rect.intersects(shape.frame)
    }
    let cards = notes.filter { note in
      rect.intersects(note.frame)
    }.map(\.id) + figures.filter { figure in
      rect.intersects(figure.frame)
    }.map(\.id)
    let lines = connectors.filter { connector in
      connector.points.allSatisfy(rect.contains)
        && (connector.label.map { label in Self.covers(rect, label.frame) } ?? true)
    }
    return Set(boxes.map(\.id) + cards + lines.map(\.id))
  }

  /// Whether the outer rectangle holds every point of the inner one.
  private static func covers(
    _ outer: Rect,
    _ inner: Rect,
  ) -> Bool {
    outer.minX <= inner.minX && outer.minY <= inner.minY
      && inner.maxX <= outer.maxX && inner.maxY <= outer.maxY
  }
}
