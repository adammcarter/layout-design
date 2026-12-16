import CoreDiagram
import CoreGeometry

public extension CanvasSession {
  /// The batch that lines the selection of the stored diagram, drawn as the scene, up on the line.
  /// It moves the selected shapes, notes and figures that no other selected shape holds, at least
  /// two of them, each by its own offset from where the scene drew it: left edges to the leftmost,
  /// right edges to the rightmost, middles across to the middle across of their bounds, and
  /// likewise down for top, bottom and middle; the other axis stays. The batch is the one a drag
  /// saves for those offsets (`ItemMoves`): a group takes what it holds along, the notes on a moved
  /// box travel with it, and everything else with no saved place is pinned where it was drawn.
  /// Empty when nothing would move, and whenever the session is not at rest.
  func alignment(
    _ line: AlignLine,
    on scene: DiagramScene,
    of diagram: Diagram,
  ) -> [DiagramEdit] {
    let items = arranged(on: scene, of: diagram)
    guard isAtRest, let bounds = Self.union(of: items.map(\.frame)) else {
      return []
    }

    var offsets: [ItemIdentifier: Point] = [:]
    for item in items {
      let frame = item.frame
      offsets[item.id] = switch line {
      case .left: Point(x: bounds.minX - frame.minX, y: 0)
      case .centre: Point(x: bounds.center.x - frame.center.x, y: 0)
      case .right: Point(x: bounds.maxX - frame.maxX, y: 0)
      case .top: Point(x: 0, y: bounds.minY - frame.minY)
      case .middle: Point(x: 0, y: bounds.center.y - frame.center.y)
      case .bottom: Point(x: 0, y: bounds.maxY - frame.maxY)
      }
    }
    return Self.moves(by: offsets, on: scene, of: diagram)
  }

  /// The batch that spaces the selection of the stored diagram, drawn as the scene, out evenly
  /// along the axis. It takes the same items as `alignment(_:on:of:)`, at least three, in their
  /// order along the axis (by their left edge, then their top, then their id; down, by their top,
  /// then their left, then their id): the first and the last stay, and the others move along the
  /// axis only, so that the gaps between each one's far edge and the next one's near edge are
  /// equal, which may be below zero when they overlap. The same sort of batch as an align. Empty
  /// when nothing would move, and whenever the session is not at rest.
  func distribution(
    _ axis: DistributeAxis,
    on scene: DiagramScene,
    of diagram: Diagram,
  ) -> [DiagramEdit] {
    let isAcross = axis == .horizontal
    let items = arranged(on: scene, of: diagram).sorted { first, second in
      let one = first.frame
      let other = second.frame
      return isAcross
        ? (one.minX, one.minY, first.id.rawValue) < (other.minX, other.minY, second.id.rawValue)
        : (one.minY, one.minX, first.id.rawValue) < (other.minY, other.minX, second.id.rawValue)
    }
    guard isAtRest, let first = items.first, let last = items.last else {
      return []
    }

    let start = { (frame: Rect) in
      isAcross ? frame.minX : frame.minY
    }
    let length = { (frame: Rect) in
      isAcross ? frame.size.width : frame.size.height
    }
    let span = start(last.frame) + length(last.frame) - start(first.frame)
    let total = items.map { item in
      length(item.frame)
    }.reduce(0, +)
    let gap = (span - total) / Double(items.count - 1)
    var next = start(first.frame) + length(first.frame) + gap
    var offsets: [ItemIdentifier: Point] = [:]
    for item in items.dropFirst().dropLast() {
      let travel = next - start(item.frame)
      offsets[item.id] = isAcross ? Point(x: travel, y: 0) : Point(x: 0, y: travel)
      next += length(item.frame) + gap
    }
    return Self.moves(by: offsets, on: scene, of: diagram)
  }
}

extension CanvasSession {
  /// The selected shapes, notes and figures of the scene that no other selected shape holds, with
  /// the frames they are drawn in: a selected group stands for what it holds.
  func arranged(
    on scene: DiagramScene,
    of diagram: Diagram,
  ) -> [(id: ItemIdentifier, frame: Rect)] {
    let nesting = ShapeNesting(diagram.shapes)
    let shapes = scene.shapes.filter { shape in
      selection.contains(shape.id)
        && nesting.holders(of: shape.id).subtracting([shape.id]).isDisjoint(with: selection)
    }
    let notes = scene.notes.filter { note in
      selection.contains(note.id)
    }
    let figures = scene.figures.filter { figure in
      selection.contains(figure.id)
    }
    return shapes.map { shape in
      (shape.id, shape.frame)
    } + notes.map { note in
      (note.id, note.frame)
    } + figures.map { figure in
      (figure.id, figure.frame)
    }
  }

  /// The batch of a drag that moves each item by its offset, `ItemMoves`; empty when no offset
  /// moves anything.
  static func moves(
    by offsets: [ItemIdentifier: Point],
    on scene: DiagramScene,
    of diagram: Diagram,
  ) -> [DiagramEdit] {
    guard offsets.values.contains(where: { $0 != .zero }) else {
      return []
    }

    return ItemMoves(offsets: offsets, origins: origins(in: scene)).edits(on: diagram)
  }

  /// The smallest rectangle holding every frame; none for none.
  static func union(of frames: [Rect]) -> Rect? {
    frames.dropFirst().reduce(frames.first) { bounds, frame in
      bounds?.union(frame)
    }
  }
}
