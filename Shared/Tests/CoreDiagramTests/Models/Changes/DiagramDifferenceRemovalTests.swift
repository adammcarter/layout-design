import CoreDiagram
import Testing

/// A removed shape's connectors and notes are told apart from items removed on their own, by
/// what they hung on in the earlier diagram; the shapes of a removed frame move up to its
/// container, which reads as a change of structure.
struct DiagramDifferenceRemovalTests {
  @Test
  func `a removed shape gives the connectors and notes that hung on it`() throws {
    let before = try RemovalSample.diagram()
    let after = try before.applying([.remove(Sample.identifier("api"))])

    let difference = DiagramDifference(from: before, to: after)

    let api = try Sample.identifier("api")
    #expect(difference.shapes.removed.map(\.id.rawValue) == ["api"])
    #expect(difference.connectorsRemoved(withShape: api).map(\.id.rawValue) == [
      "web--api",
      "api--db",
    ])
    #expect(difference.notesRemoved(with: api).map(\.id.rawValue) == [
      "note-4",
      "note-2",
      "note-5",
    ])
  }

  @Test
  func `a removed connector gives the notes pinned to it`() throws {
    let before = try RemovalSample.diagram()
    let after = try before.applying([.remove(Sample.identifier("web--api"))])

    let difference = DiagramDifference(from: before, to: after)

    let connector = try Sample.identifier("web--api")
    #expect(difference.connectors.removed.map(\.id.rawValue) == ["web--api"])
    #expect(difference.notesRemoved(with: connector).map(\.id.rawValue) == ["note-5"])
    #expect(try difference.connectorsRemoved(withShape: Sample.identifier("web")).isEmpty)
    #expect(try difference.notesRemoved(with: Sample.identifier("web")).isEmpty)
  }

  @Test
  func `a connector removed between two removed shapes hangs on both`() throws {
    let before = try RemovalSample.diagram()
    let after = try before.applying([
      .remove(Sample.identifier("web")),
      .remove(Sample.identifier("api")),
    ])

    let difference = DiagramDifference(from: before, to: after)

    let web = try difference.connectorsRemoved(withShape: Sample.identifier("web"))
    let api = try difference.connectorsRemoved(withShape: Sample.identifier("api"))
    #expect(web.map(\.id.rawValue) == ["web--api", "web--db"])
    #expect(api.map(\.id.rawValue) == ["web--api", "api--db"])
  }

  @Test
  func `items removed on their own hang on no shape that stayed`() throws {
    let before = try RemovalSample.diagram()
    let after = try before.applying([
      .remove(Sample.identifier("cache--db")),
      .remove(Sample.identifier("note-1")),
    ])

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.connectors.removed.map(\.id.rawValue) == ["cache--db"])
    #expect(difference.notes.removed.map(\.id.rawValue) == ["note-1"])
    for shape in ["cache", "db", "web"] {
      #expect(try difference.connectorsRemoved(withShape: Sample.identifier(shape)).isEmpty)
      #expect(try difference.notesRemoved(with: Sample.identifier(shape)).isEmpty)
    }
  }

  @Test
  func `a removed frame moves its shapes up to its container as a change of structure`() throws {
    let before = try RemovalSample.diagram()
    let after = try before.applying([.remove(Sample.identifier("system"))])

    let difference = DiagramDifference(from: before, to: after)

    let system = try Sample.identifier("system")
    #expect(difference.shapes.removed.map(\.id.rawValue) == ["system"])
    #expect(difference.shapes.changed.map(\.after.id.rawValue) == ["web", "api"])
    #expect(difference.shapes.changed.map(\.parts) == [.structure, .structure])
    #expect(difference.shapes.changed.map(\.before.container?.rawValue) == ["system", "system"])
    #expect(difference.shapes.changed.map(\.after.container?.rawValue) == ["outer", "outer"])
    #expect(difference.connectorsRemoved(withShape: system).isEmpty)
    #expect(difference.notesRemoved(with: system).isEmpty)
    #expect(difference.connectors.isEmpty)
    #expect(difference.notes.isEmpty)
  }
}
