import CoreDiagram
import CoreGeometry
import Testing

struct DiagramDifferenceFigureTests {
  /// One change to one field of `figure-1` in `FigureSample.diagram()`, and the part it
  /// reads as.
  struct Case: Sendable, CustomTestStringConvertible {
    let testDescription: String
    let parts: ChangedParts
    let change: @Sendable (inout DiagramFigure) throws -> Void
  }

  static let cases: [Case] = [
    Case(testDescription: "title", parts: .text) { $0.title = "Renamed" },
    Case(testDescription: "source", parts: .text) { $0.source = "c -> d" },
    Case(testDescription: "size", parts: .size) { figure in
      figure.size = Size(width: 90, height: 90)
    },
    Case(testDescription: "notation", parts: .structure) { figure in
      figure.notation = try FigureNotation(validating: "other")
    },
    Case(testDescription: "placed by a person", parts: .moved) { figure in
      figure.position = EditSample.position(x: 5, y: 6)
    },
    Case(testDescription: "placed by layout", parts: .laidOut) { figure in
      figure.position = EditSample.position(x: 5, y: 6, isPlacedByPerson: false)
    },
    Case(testDescription: "title, size and place", parts: [.text, .size, .moved]) { figure in
      figure.title = "Renamed"
      figure.size = Size(width: 90, height: 90)
      figure.position = EditSample.position(x: 5, y: 6)
    },
  ]

  @Test(arguments: cases)
  func `each changed figure field is reported under its part`(testCase: Case) throws {
    let before = try FigureSample.diagram()
    var figure = before.figures[0]
    try testCase.change(&figure)
    let after = try before.applying([.changeFigure(figure)])

    let difference = DiagramDifference(from: before, to: after)

    try #require(difference.figures.changed.count == 1)
    let change = difference.figures.changed[0]
    #expect(change.before == before.figures[0])
    #expect(change.after == figure)
    #expect(change.parts == testCase.parts)
    #expect(difference.figures.added.isEmpty)
    #expect(difference.figures.removed.isEmpty)
    #expect(!difference.isEmpty)
    #expect(difference.isNoticeable == (testCase.parts != .laidOut))
  }

  @Test
  func `a figure sent back to auto-layout is laid out, not noticed`() throws {
    let before = try FigureSample.diagram()
    let after = try before.applying([.move(Sample.identifier("figure-2"), to: nil)])

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.figures.changed.map(\.parts) == [.laidOut])
    #expect(!difference.isEmpty)
    #expect(!difference.isNoticeable)
  }

  @Test
  func `an added figure is reported as added and noticed`() throws {
    let before = try FigureSample.diagram()
    let added = try FigureSample.figure("figure-3")
    let after = try before.applying([.addFigure(added)])

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.figures.added == [added])
    #expect(difference.figures.removed.isEmpty)
    #expect(difference.figures.changed.isEmpty)
    #expect(difference.shapes.isEmpty)
    #expect(difference.isNoticeable)
  }

  @Test
  func `a removed figure is reported as removed and noticed`() throws {
    let before = try FigureSample.diagram()
    let after = try before.applying([.remove(Sample.identifier("figure-1"))])

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.figures.removed == [before.figures[0]])
    #expect(difference.figures.added.isEmpty)
    #expect(difference.notes.isEmpty)
    #expect(difference.isNoticeable)
  }

  @Test
  func `reordered figures are reported as reordered and noticed`() throws {
    let before = try FigureSample.diagram()
    let after = try before.applying([.reorder(Sample.identifier("figure-2"), place: 0)])

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.figures.isReordered)
    #expect(difference.figures.changed.isEmpty)
    #expect(difference.isNoticeable)
  }

  @Test
  func `two diagrams with the same figures differ in nothing`() throws {
    let difference = try DiagramDifference(from: FigureSample.diagram(), to: FigureSample.diagram())

    #expect(difference.figures.isEmpty)
    #expect(difference.isEmpty)
    #expect(!difference.isNoticeable)
  }
}
