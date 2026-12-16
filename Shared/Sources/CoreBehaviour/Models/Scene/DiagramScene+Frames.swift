import CoreDiagram
import CoreGeometry

extension DiagramScene {
  /// Where every shape of a diagram sits, and the order the shapes are drawn in. A diagram
  /// with nothing placed is arranged, frames as groups round their shapes. In a diagram where
  /// some shape is placed, the placed shapes keep their places, the rest land beside their
  /// neighbours, and frames wrap what they hold. A diagram with nothing placed that cannot be
  /// arranged has its shapes parked in a row from the origin. With no shape placed, the block
  /// laid out from the origin then moves down clear of every placed figure's or free note's card.
  struct ShapeFrames {
    let drawingOrder: [DiagramShape]
    private(set) var frames: [ItemIdentifier: Rect] = [:]

    init(
      diagram: Diagram,
      measurer: some TextMeasuring,
    ) {
      let shapes = diagram.shapes
      let shapesByIdentifier = Dictionary(
        zip(shapes.map(\.id), shapes),
        uniquingKeysWith: { first, _ in first },
      )
      let depths = shapes.map { shape in
        Self.depth(of: shape, in: shapesByIdentifier)
      }
      let nesting = ShapeNesting(shapes)
      let isWrapping = shapes.map(nesting.isWrapping)

      drawingOrder = Self.drawingOrder(of: shapes, depths: depths)
      guard !Self.isArrangeable(shapes) else {
        arrange(diagram, measurer: measurer)
        clearPlacedCards(of: diagram, measurer: measurer)
        return
      }

      let wrapping = zip(zip(shapes, depths), isWrapping).filter(\.1).map(\.0)
      let unwrapped = zip(shapes, isWrapping).filter { !$0.1 }.map(\.0)
      guard shapes.contains(where: { $0.position != nil }) else {
        park(unwrapped, measurer: measurer)
        wrapFrames(wrapping, around: shapes)
        clearPlacedCards(of: diagram, measurer: measurer)
        return
      }

      placeSaved(unwrapped, measurer: measurer)
      wrapFrames(wrapping, around: shapes)
      land(
        unwrapped.filter { $0.position == nil },
        in: diagram,
        wrapping: wrapping,
        measurer: measurer,
      )
    }

    /// The shape's frame. Every shape of the diagram has one.
    func frame(of shape: DiagramShape) -> Rect {
      frames[shape.id] ?? Rect(origin: .zero, size: .zero)
    }

    /// Sets a shape's frame.
    mutating func place(
      _ shape: DiagramShape,
      in frame: Rect,
    ) {
      frames[shape.id] = frame
    }

    /// Places every shape with a position there.
    private mutating func placeSaved(
      _ shapes: [DiagramShape],
      measurer: some TextMeasuring,
    ) {
      for shape in shapes {
        if let position = shape.position {
          frames[shape.id] = Rect(
            origin: position.point,
            size: ShapeMetrics.size(of: shape, measurer: measurer),
          )
        }
      }
    }

    /// Parks every shape in one row from the origin.
    private mutating func park(
      _ shapes: [DiagramShape],
      measurer: some TextMeasuring,
    ) {
      var left = 0.0
      let top = 0.0
      for shape in shapes {
        let size = ShapeMetrics.size(of: shape, measurer: measurer)
        frames[shape.id] = Rect(
          origin: Point(x: left, y: top),
          size: size,
        )
        left += size.width + ShapeMetrics.parkingGap
      }
    }

    /// Wraps each unsized frame around the shapes inside it, inner frames before outer ones.
    mutating func wrapFrames(
      _ wrapping: [(shape: DiagramShape, depth: Int)],
      around shapes: [DiagramShape],
    ) {
      for (frameShape, _) in wrapping.sorted(by: { $0.depth > $1.depth }) {
        var contents: Rect?
        for shape in shapes where shape.container == frameShape.id {
          if let frame = frames[shape.id] {
            contents = contents?.union(frame) ?? frame
          }
        }

        if let contents {
          frames[frameShape.id] = ShapeMetrics.frame(wrapping: contents)
        }
      }
    }

    /// How many frames hold the shape, directly or through other frames.
    private static func depth(
      of shape: DiagramShape,
      in shapesByIdentifier: [ItemIdentifier: DiagramShape],
    ) -> Int {
      var depth = 0
      var container = shape.container
      while let identifier = container, depth < shapesByIdentifier.count {
        depth += 1
        container = shapesByIdentifier[identifier]?.container
      }
      return depth
    }

    /// Frames first, outermost before inner, then every other shape in diagram order.
    private static func drawingOrder(
      of shapes: [DiagramShape],
      depths: [Int],
    ) -> [DiagramShape] {
      let frames = zip(shapes, depths)
        .enumerated()
        .filter { $0.element.0.form == .frame }
        .sorted { first, second in
          (first.element.1, first.offset) < (second.element.1, second.offset)
        }
        .map(\.element.0)
      let others = shapes.filter { $0.form != .frame }

      return frames + others
    }
  }
}
