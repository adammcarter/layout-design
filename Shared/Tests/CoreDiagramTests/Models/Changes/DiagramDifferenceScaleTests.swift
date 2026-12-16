import CoreDiagram
import Testing

/// Comparing two big diagrams takes time in step with their size, not its square.
struct DiagramDifferenceScaleTests {
  static let count = 3000

  @Test
  func `two big diagrams are compared quickly`() throws {
    let before = try Self.chain(count: Self.count)
    let after = try before.applying([
      .setTitle("Bigger"),
      .reorder(Sample.identifier("shape-0"), place: Self.count - 1),
      .remove(Sample.identifier("shape-10")),
      .changeNote(Sample.note("note-20", pinnedTo: "shape-21")),
    ])
    let clock = ContinuousClock()

    var difference: DiagramDifference?
    let elapsed = clock.measure {
      difference = DiagramDifference(from: before, to: after)
    }

    #expect(elapsed < .seconds(1))
    #expect(difference?.shapes.isReordered == true)
    #expect(difference?.shapes.removed.map(\.id.rawValue) == ["shape-10"])
    #expect(difference?.connectors.removed.count == 2)
    #expect(difference?.notes.changed.map(\.parts) == [.structure])
  }

  /// A row of shapes, each joined to the next, with a note pinned to each shape.
  private static func chain(count: Int) throws -> Diagram {
    let shapes = try (0 ..< count).map { index in
      try Sample.shape("shape-\(index)")
    }
    let connectors = try (1 ..< count).map { index in
      try Sample.connector("link-\(index)", from: "shape-\(index - 1)", to: "shape-\(index)")
    }
    let notes = try (0 ..< count).map { index in
      try Sample.note("note-\(index)", pinnedTo: "shape-\(index)")
    }
    return try Sample.diagram(shapes: shapes, connectors: connectors, notes: notes)
  }
}
