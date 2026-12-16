import CoreDiagram
import Testing

/// An add with a place puts the item at that place in its list; a place outside the list is
/// refused. An add with none goes last (`DiagramApplyingTests`).
struct DiagramApplyingPlaceTests {
  @Test(arguments: 0 ... 4)
  func `a shape added at a place goes there and nothing else changes`(place: Int) throws {
    let diagram = try EditSample.diagram()
    let cache = try EditSample.shape("cache")

    let edited = try diagram.applying([.insertShape(cache, place: place)])

    var shapes = try EditSample.shapes()
    shapes.insert(cache, at: place)
    #expect(try edited == EditSample.diagram(shapes: shapes))
  }

  @Test(arguments: 0 ... 2)
  func `a connector added at a place goes there and nothing else changes`(place: Int) throws {
    let diagram = try EditSample.diagram()
    let connector = try Sample.connector("web--db", from: "web", to: "db")

    let edited = try diagram.applying([.insertConnector(connector, place: place)])

    var connectors = try EditSample.connectors()
    connectors.insert(connector, at: place)
    #expect(try edited == EditSample.diagram(connectors: connectors))
  }

  @Test(arguments: 0 ... 3)
  func `a note added at a place goes there and nothing else changes`(place: Int) throws {
    let diagram = try EditSample.diagram()
    let note = try Sample.note("note-4", pinnedTo: "db")

    let edited = try diagram.applying([.insertNote(note, place: place)])

    var notes = try EditSample.notes()
    notes.insert(note, at: place)
    #expect(try edited == EditSample.diagram(notes: notes))
  }

  @Test(arguments: [-1, 5, 40])
  func `a shape's place outside its list is refused`(place: Int) throws {
    let diagram = try EditSample.diagram()
    let cache = try EditSample.shape("cache")

    #expect(throws: DiagramError.placeOutOfRange(item: cache.id, place: place)) {
      try diagram.applying([.insertShape(cache, place: place)])
    }
  }

  @Test(arguments: [-1, 3])
  func `a connector's place outside its list is refused`(place: Int) throws {
    let diagram = try EditSample.diagram()
    let connector = try Sample.connector("web--db", from: "web", to: "db")

    #expect(throws: DiagramError.placeOutOfRange(item: connector.id, place: place)) {
      try diagram.applying([.insertConnector(connector, place: place)])
    }
  }

  @Test(arguments: [-1, 4])
  func `a note's place outside its list is refused`(place: Int) throws {
    let diagram = try EditSample.diagram()
    let note = try Sample.note("note-4", pinnedTo: "db")

    #expect(throws: DiagramError.placeOutOfRange(item: note.id, place: place)) {
      try diagram.applying([.insertNote(note, place: place)])
    }
  }

  @Test
  func `an added item is checked as an add is: a taken id is refused`() throws {
    let diagram = try EditSample.diagram()
    let web = try Sample.shape("web")

    #expect(throws: DiagramError.duplicateIdentifier(web.id)) {
      try diagram.applying([.insertShape(web, place: 0)])
    }
  }
}
