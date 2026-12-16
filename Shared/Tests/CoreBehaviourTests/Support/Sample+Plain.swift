import CoreBehaviour
import CoreDiagram
import CoreGeometry

extension Sample {
  /// A scene shape of the form over the frame, made straight from plain values.
  static func plainShape(
    _ id: String,
    form: ShapeForm = .rectangle,
    frame: Rect,
  ) throws -> SceneShape {
    try SceneShape(
      id: identifier(id),
      form: form,
      frame: frame,
      cornerRadius: 0,
      fill: fill,
      outline: outline,
      hasBase: true,
      icon: nil,
      texts: [],
      badge: nil,
    )
  }

  /// A note's card over the frame, made straight from plain values.
  static func plainNote(
    _ id: String,
    frame: Rect,
  ) throws -> SceneNote {
    try SceneNote(
      id: identifier(id),
      frame: frame,
      texts: [],
      pin: nil,
    )
  }

  /// A connector through the points, with a label's pill over the frame when one is given,
  /// made straight from plain values.
  static func plainConnector(
    _ id: String,
    points: [Point],
    label: Rect? = nil,
  ) throws -> SceneConnector {
    try SceneConnector(
      id: identifier(id),
      points: points,
      line: line,
      startHead: nil,
      endHead: nil,
      label: label.map { frame in
        SceneLabel(frame: frame, cornerRadius: 6, texts: [])
      },
      badge: nil,
    )
  }

  /// A scene of the shapes, connectors and cards, drawn in the order given; its bounds hold
  /// the shapes and the cards.
  static func plainScene(
    _ shapes: [SceneShape],
    connectors: [SceneConnector] = [],
    notes: [SceneNote] = [],
  ) -> DiagramScene {
    var bounds: Rect?
    for frame in shapes.map(\.frame) + notes.map(\.frame) {
      bounds = bounds?.union(frame) ?? frame
    }
    return DiagramScene(
      shapes: shapes,
      connectors: connectors,
      notes: notes,
      bounds: bounds,
    )
  }

  /// The set of identifiers.
  static func identifiers(_ names: [String]) throws -> Set<ItemIdentifier> {
    try Set(
      names.map { name in
        try identifier(name)
      },
    )
  }
}
