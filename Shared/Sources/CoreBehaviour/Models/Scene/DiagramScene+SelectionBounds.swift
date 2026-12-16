import CoreGeometry

public extension DiagramScene {
  /// The smallest rectangle round everything marked selected, in the scene's units: the frame of
  /// each selected shape (a group's frame holds what it holds), the card of each selected note and
  /// figure, and the corners of each selected connector's line with its label's pill. Nil when
  /// nothing is selected.
  var selectionBounds: Rect? {
    let shapeFrames = shapes.filter(\.isSelected).map(\.frame)
    let cards = notes.filter(\.isSelected).map(\.frame) + figures.filter(\.isSelected).map(\.frame)
    let routes = connectors.filter(\.isSelected).flatMap { connector in
      connector.points.map { point in
        Rect(origin: point, size: .zero)
      } + [connector.label?.frame].compactMap(\.self)
    }

    var bounds: Rect?
    for frame in shapeFrames + cards + routes {
      bounds = bounds?.union(frame) ?? frame
    }
    return bounds
  }
}
