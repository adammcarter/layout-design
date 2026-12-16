import CoreDiagram
import CoreGeometry
import Testing

struct DiagramApplyingFigureTests {
  private static func identifier(_ text: String) throws -> ItemIdentifier {
    try Sample.identifier(text)
  }

  @Test
  func `an added figure goes after every other figure and changes nothing else`() throws {
    let diagram = try FigureSample.diagram()
    let added = try FigureSample.figure("figure-3", title: "Third")

    let edited = try diagram.applying([.addFigure(added)])

    #expect(try edited.figures == FigureSample.figures() + [added])
    #expect(edited.shapes == diagram.shapes)
    #expect(edited.connectors == diagram.connectors)
    #expect(edited.notes == diagram.notes)
  }

  @Test(arguments: [0, 1, 2])
  func `an inserted figure lands at its place`(place: Int) throws {
    let diagram = try FigureSample.diagram()
    let added = try FigureSample.figure("figure-3")
    var expected = try FigureSample.figures()
    expected.insert(added, at: place)

    let edited = try diagram.applying([.insertFigure(added, place: place)])

    #expect(edited.figures == expected)
  }

  @Test(arguments: [-1, 3])
  func `a figure inserted past its list is refused`(place: Int) throws {
    let diagram = try FigureSample.diagram()
    let added = try FigureSample.figure("figure-3")

    #expect(throws: DiagramError.placeOutOfRange(item: added.id, place: place)) {
      try diagram.applying([.insertFigure(added, place: place)])
    }
  }

  @Test(arguments: ["db", "web--api", "note-1", "figure-1"])
  func `a figure added with a taken id is refused`(taken: String) throws {
    let diagram = try FigureSample.diagram()

    #expect(throws: try DiagramError.duplicateIdentifier(Self.identifier(taken))) {
      try diagram.applying([.addFigure(FigureSample.figure(taken))])
    }
  }

  @Test
  func `a changed figure takes every given field and keeps its place`() throws {
    let diagram = try FigureSample.diagram()
    let changed = try DiagramFigure(
      id: Self.identifier("figure-1"),
      title: "Renamed",
      notation: FigureSample.notation("other"),
      source: "b -> c",
      position: EditSample.position(x: 1, y: 2),
      size: Size(width: 100, height: 60),
    )

    let edited = try diagram.applying([.changeFigure(changed)])

    #expect(try edited.figures == [changed, FigureSample.figures()[1]])
  }

  @Test
  func `a change that breaks a figure rule is refused`() throws {
    let diagram = try FigureSample.diagram()

    #expect(throws: try DiagramError.figureSourceBlank(Self.identifier("figure-1"))) {
      try diagram.applying([.changeFigure(FigureSample.figure("figure-1", source: "  "))])
    }
  }

  @Test
  func `a change of a figure that is not there is refused`() throws {
    let diagram = try FigureSample.diagram()

    #expect(throws: try DiagramError.itemNotFound(Self.identifier("ghost"))) {
      try diagram.applying([.changeFigure(FigureSample.figure("ghost"))])
    }
  }

  @Test
  func `a change of the wrong sort is refused both ways`() throws {
    let diagram = try FigureSample.diagram()

    #expect(throws: try DiagramError.wrongSortOfItem(Self.identifier("db"))) {
      try diagram.applying([.changeFigure(FigureSample.figure("db"))])
    }
    #expect(throws: try DiagramError.wrongSortOfItem(Self.identifier("figure-1"))) {
      try diagram.applying([.changeShape(Sample.shape("figure-1"))])
    }
  }

  @Test(arguments: [EditSample.position(x: 7, y: -3), nil])
  func `a moved figure takes the position and nothing else changes`(
    position: DiagramPosition?,
  ) throws {
    let diagram = try FigureSample.diagram()
    var expected = try FigureSample.figures()
    expected[1].position = position

    let edited = try diagram.applying([.move(Self.identifier("figure-2"), to: position)])

    #expect(edited.figures == expected)
  }

  @Test
  func `a figure is not resized through resize`() throws {
    let diagram = try FigureSample.diagram()

    #expect(throws: try DiagramError.wrongSortOfItem(Self.identifier("figure-1"))) {
      try diagram.applying([.resize(Self.identifier("figure-1"), to: Size(width: 90, height: 90))])
    }
  }

  @Test
  func `a removed figure goes alone`() throws {
    let diagram = try FigureSample.diagram()

    let edited = try diagram.applying([.remove(Self.identifier("figure-1"))])

    #expect(try edited == FigureSample.diagram(figures: [FigureSample.figures()[1]]))
  }

  @Test(arguments: ["system", "api", "db", "web--api", "note-1"])
  func `removing another item leaves the figures alone`(item: String) throws {
    let diagram = try FigureSample.diagram()

    let edited = try diagram.applying([.remove(Self.identifier(item))])

    #expect(try edited.figures == FigureSample.figures())
  }

  @Test
  func `a reordered figure moves within its own list`() throws {
    let diagram = try FigureSample.diagram()

    let edited = try diagram.applying([.reorder(Self.identifier("figure-2"), place: 0)])

    #expect(try edited.figures == FigureSample.figures().reversed())
    #expect(edited.shapes == diagram.shapes)
  }

  @Test(arguments: [-1, 2])
  func `a figure reordered past its list is refused`(place: Int) throws {
    let diagram = try FigureSample.diagram()
    let figure = try Self.identifier("figure-1")

    #expect(throws: DiagramError.placeOutOfRange(item: figure, place: place)) {
      try diagram.applying([.reorder(figure, place: place)])
    }
  }

  @Test
  func `an arrow added to a figure is refused as not a shape`() throws {
    let diagram = try FigureSample.diagram()

    #expect(
      throws: try DiagramError.connectorEndNotAShape(
        connector: Self.identifier("web--figure-1"),
        end: Self.identifier("figure-1"),
      ),
    ) {
      try diagram.applying([.addConnector(Sample.connector(
        "web--figure-1",
        from: "web",
        to: "figure-1",
      ))])
    }
  }

  @Test
  func `a note pinned to a figure by an edit is refused`() throws {
    let diagram = try FigureSample.diagram()

    #expect(
      throws: try DiagramError.noteTargetIsAFigure(
        note: Self.identifier("note-4"),
        target: Self.identifier("figure-2"),
      ),
    ) {
      try diagram.applying([.addNote(Sample.note("note-4", pinnedTo: "figure-2"))])
    }
  }
}
