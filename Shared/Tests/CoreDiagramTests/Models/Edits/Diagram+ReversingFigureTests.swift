import CoreDiagram
import CoreGeometry
import Testing

struct DiagramReversingFigureTests {
  static let batches: [EditBatch] = [
    EditBatch(testDescription: "an added figure") {
      try [.addFigure(FigureSample.figure("figure-3"))]
    },
    EditBatch(testDescription: "a figure inserted first") {
      try [.insertFigure(FigureSample.figure("figure-3"), place: 0)]
    },
    EditBatch(testDescription: "a changed figure") {
      try [
        .changeFigure(
          FigureSample.figure(
            "figure-2",
            title: "Now titled",
            source: "x -> y",
            size: Size(width: 80, height: 90),
          ),
        ),
      ]
    },
    EditBatch(testDescription: "a figure moved from no place") {
      try [.move(Sample.identifier("figure-1"), to: EditSample.position(x: 3, y: 4))]
    },
    EditBatch(testDescription: "a figure sent back to auto-layout") {
      try [.move(Sample.identifier("figure-2"), to: nil)]
    },
    EditBatch(testDescription: "the first figure removed") {
      try [.remove(Sample.identifier("figure-1"))]
    },
    EditBatch(testDescription: "the last figure removed") {
      try [.remove(Sample.identifier("figure-2"))]
    },
    EditBatch(testDescription: "a figure reordered") {
      try [.reorder(Sample.identifier("figure-2"), place: 0)]
    },
    EditBatch(testDescription: "both figures removed, then a shape removed") {
      try [
        .remove(Sample.identifier("figure-2")),
        .remove(Sample.identifier("figure-1")),
        .remove(Sample.identifier("api")),
      ]
    },
    EditBatch(testDescription: "a figure added, changed, moved, reordered and removed") {
      let added = try FigureSample.figure("figure-3")
      let first = try Sample.identifier("figure-1")
      var changed = added
      changed.title = "Changed"
      return [
        .addFigure(added),
        .changeFigure(changed),
        .move(added.id, to: EditSample.position(x: 9, y: 9)),
        .reorder(added.id, place: 0),
        .remove(first),
      ]
    },
  ]

  @Test(arguments: batches)
  func `a figure batch and then its reverse give the diagram back exactly`(
    batch: EditBatch,
  ) throws {
    let diagram = try FigureSample.diagram()
    let edits = try batch.makeEdits()
    let edited = try diagram.applying(edits)

    let reversed = try #require(try diagram.reversing(edits))

    #expect(edited != diagram)
    #expect(try edited.applying(reversed) == diagram)
  }

  @Test(arguments: batches)
  func `the reverse of a figure batch's reverse gives the edited diagram again`(
    batch: EditBatch,
  ) throws {
    let diagram = try FigureSample.diagram()
    let edits = try batch.makeEdits()
    let edited = try diagram.applying(edits)
    let reversed = try #require(try diagram.reversing(edits))

    let again = try #require(try edited.reversing(reversed))

    #expect(try diagram.applying(again) == edited)
  }

  @Test
  func `a removed figure is put back at its place`() throws {
    let diagram = try FigureSample.diagram()
    let first = try FigureSample.figures()[0]

    let reversed = try diagram.reversing([.remove(first.id)])

    #expect(reversed == [.insertFigure(first, place: 0)])
  }

  @Test
  func `a changed figure is taken back to the whole figure it replaced`() throws {
    let diagram = try FigureSample.diagram()
    let before = try FigureSample.figures()[1]
    var after = before
    after.source = "changed"

    let reversed = try diagram.reversing([.changeFigure(after)])

    #expect(reversed == [.changeFigure(before)])
  }
}
