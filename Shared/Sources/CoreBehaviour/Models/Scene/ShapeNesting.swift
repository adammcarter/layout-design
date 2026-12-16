import CoreDiagram

/// Which frames hold which shapes in a diagram, worked out once from the shapes' containers.
struct ShapeNesting {
  private let containers: [ItemIdentifier: ItemIdentifier]
  private let holding: Set<ItemIdentifier>

  init(_ shapes: [DiagramShape]) {
    var containers: [ItemIdentifier: ItemIdentifier] = [:]
    for shape in shapes {
      containers[shape.id] = shape.container
    }
    self.containers = containers
    holding = Set(shapes.compactMap(\.container))
  }

  /// Whether the shape is a frame that wraps what it holds: one with no size of its own that
  /// holds some shape. Its position is never used.
  func isWrapping(_ shape: DiagramShape) -> Bool {
    shape.form == .frame && shape.size == nil && holding.contains(shape.id)
  }

  /// The shape itself and every frame that holds it, directly or through other frames.
  func holders(of shape: ItemIdentifier) -> Set<ItemIdentifier> {
    Set(chain(of: shape))
  }

  /// The shape itself, then the frame that holds it, then the frame that holds that one, and
  /// so on outwards.
  func chain(of shape: ItemIdentifier) -> [ItemIdentifier] {
    var chain = [shape]
    var seen: Set = [shape]
    var container = containers[shape]
    while let identifier = container, seen.insert(identifier).inserted {
      chain.append(identifier)
      container = containers[identifier]
    }
    return chain
  }
}
