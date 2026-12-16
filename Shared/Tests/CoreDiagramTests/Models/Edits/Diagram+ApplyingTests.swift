import CoreDiagram
import CoreGeometry
import Testing

struct DiagramApplyingTests {
  @Test
  func `setting the title changes only the title`() throws {
    let diagram = try EditSample.diagram()

    let edited = try diagram.applying([.setTitle("Checkout")])

    #expect(try edited == EditSample.diagram(title: "Checkout"))
  }

  @Test
  func `setting the direction changes only the direction`() throws {
    let diagram = try EditSample.diagram()

    let edited = try diagram.applying([.setDirection(.right)])

    #expect(try edited == EditSample.diagram(direction: .right))
  }

  @Test
  func `an added shape goes last and nothing else changes`() throws {
    let diagram = try EditSample.diagram()
    let cache = try EditSample.shape("cache", container: "system")

    let edited = try diagram.applying([.addShape(cache)])

    #expect(try edited == EditSample.diagram(shapes: EditSample.shapes() + [cache]))
  }

  @Test
  func `an added connector goes last and nothing else changes`() throws {
    let diagram = try EditSample.diagram()
    let connector = try Sample.connector("web--db", from: "web", to: "db")

    let edited = try diagram.applying([.addConnector(connector)])

    #expect(try edited == EditSample.diagram(connectors: EditSample.connectors() + [connector]))
  }

  @Test
  func `an added note goes last and nothing else changes`() throws {
    let diagram = try EditSample.diagram()
    let note = try Sample.note("note-4", pinnedTo: "db")

    let edited = try diagram.applying([.addNote(note)])

    #expect(try edited == EditSample.diagram(notes: EditSample.notes() + [note]))
  }

  @Test
  func `a changed shape keeps its place and nothing else changes`() throws {
    let diagram = try EditSample.diagram()
    let changed = try EditSample.shape("api", form: .diamond, title: "Gateway")

    let edited = try diagram.applying([.changeShape(changed)])

    let shapes = try EditSample.replacing(EditSample.shapes(), at: 2, with: changed)
    #expect(try edited == EditSample.diagram(shapes: shapes))
  }

  @Test
  func `a changed connector keeps its place and nothing else changes`() throws {
    let diagram = try EditSample.diagram()
    var changed = try Sample.connector("web--api", from: "api", to: "web")
    changed.label = "calls"

    let edited = try diagram.applying([.changeConnector(changed)])

    let connectors = try [changed, Sample.connector("api--db", from: "api", to: "db")]
    #expect(try edited == EditSample.diagram(connectors: connectors))
  }

  @Test
  func `a changed note keeps its place and nothing else changes`() throws {
    let diagram = try EditSample.diagram()
    var changed = try Sample.note("note-2", pinnedTo: "db")
    changed.text = "Moved to the database"

    let edited = try diagram.applying([.changeNote(changed)])

    let notes = try [Sample.note("note-1", pinnedTo: "web"), changed, Sample.note("note-3")]
    #expect(try edited == EditSample.diagram(notes: notes))
  }

  @Test(arguments: [true, false])
  func `a moved shape keeps the position exactly as given`(isPlacedByPerson: Bool) throws {
    let diagram = try EditSample.diagram()
    let position = EditSample.position(
      x: -12.5,
      y: 300,
      isPlacedByPerson: isPlacedByPerson,
    )

    let edited = try diagram.applying([.move(Sample.identifier("db"), to: position)])

    let moved = try EditSample.shape("db", form: .ellipse, position: position)
    let shapes = try EditSample.replacing(EditSample.shapes(), at: 3, with: moved)
    #expect(try edited == EditSample.diagram(shapes: shapes))
  }

  @Test(arguments: [true, false])
  func `a moved note keeps the position exactly as given`(isPlacedByPerson: Bool) throws {
    let diagram = try EditSample.diagram()
    let position = EditSample.position(
      x: 40,
      y: -8,
      isPlacedByPerson: isPlacedByPerson,
    )

    let edited = try diagram.applying([.move(Sample.identifier("note-3"), to: position)])

    var moved = try Sample.note("note-3")
    moved.position = position
    let notes = try Array(EditSample.notes().dropLast()) + [moved]
    #expect(try edited == EditSample.diagram(notes: notes))
  }

  @Test
  func `moving to no position sends a shape and a note back to auto-layout`() throws {
    let placed = EditSample.position(x: 10, y: 20)
    let database = try Sample.identifier("db")
    let note = try Sample.identifier("note-3")
    let diagram = try EditSample.diagram().applying([
      .move(database, to: placed),
      .move(note, to: placed),
    ])

    let edited = try diagram.applying([
      .move(database, to: nil),
      .move(note, to: nil),
    ])

    #expect(try edited == EditSample.diagram())
  }

  @Test(
    arguments: [
      Size(width: 40, height: 40),
      Size(width: 2000, height: 2000),
      Size(width: 160, height: 90),
    ],
  )
  func `a resized shape takes the size given and nothing else changes`(size: Size) throws {
    let diagram = try EditSample.diagram()

    let edited = try diagram.applying([.resize(Sample.identifier("web"), to: size)])

    let resized = try EditSample.shape("web", container: "system", size: size)
    let shapes = try EditSample.replacing(EditSample.shapes(), at: 1, with: resized)
    #expect(try edited == EditSample.diagram(shapes: shapes))
  }

  @Test
  func `resizing to no size makes a shape fit its text again`() throws {
    let web = try Sample.identifier("web")
    let diagram = try EditSample.diagram().applying([
      .resize(web, to: Size(width: 300, height: 200)),
    ])

    let edited = try diagram.applying([.resize(web, to: nil)])

    #expect(try edited == EditSample.diagram())
  }

  @Test
  func `a change may move a shape into a frame`() throws {
    let diagram = try EditSample.diagram()
    let changed = try EditSample.shape("db", form: .ellipse, container: "system")

    let edited = try diagram.applying([.changeShape(changed)])

    let shapes = try EditSample.replacing(EditSample.shapes(), at: 3, with: changed)
    #expect(try edited == EditSample.diagram(shapes: shapes))
  }
}
