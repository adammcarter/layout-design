import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// An item rings only when both scenes draw it and it does not arrive: the difference listing
/// its text as changed is not enough.
struct CanvasMotionRingTests {
  private typealias Sample = MotionSample

  @Test(arguments: ["lone", "note-free", "fig"])
  func `an item retexted that the scene before never drew neither rings nor cross-fades`(
    name: String,
  ) throws {
    let before = try Sample.diagram()
    let item = try Sample.identifier(name)
    var edits: [DiagramEdit] = []
    if var box = before.shapes.first(where: { $0.id == item }) {
      box.title = "Renamed"
      edits.append(.changeShape(box))
    }
    if var note = before.notes.first(where: { $0.id == item }) {
      note.text = "Rewritten"
      edits.append(.changeNote(note))
    }
    if var figure = before.figures.first(where: { $0.id == item }) {
      figure.source = "graph TD; x --> y"
      edits.append(.changeFigure(figure))
    }
    let after = try before.applying(edits)
    let drawn = try Sample.scene(before.applying([.remove(item)]))

    let motion = CanvasMotion(
      from: drawn,
      to: Sample.scene(after),
      difference: DiagramDifference(from: before, to: after),
      arriving: [],
    )

    #expect(motion.looks(at: 0.1).rings.isEmpty)
    #expect(motion.looks(at: 0.1).changing[item] == nil)
    #expect(motion.duration < CanvasMotion.ringTime)
  }

  @Test
  func `a retexted note that arrives with an added box arrives, with no ring`() throws {
    let before = try Sample.diagram()
    var note = try #require(before.notes.first { $0.id.rawValue == "note-free" })
    note.text = "Rewritten"
    note.pinnedTo = try Sample.identifier("new")
    let after = try before.applying([
      .addShape(Sample.box("new", at: Point(x: 600, y: 300))),
      .changeNote(note),
    ])

    let motion = try CanvasMotion(
      from: Sample.scene(before),
      to: Sample.scene(after),
      difference: DiagramDifference(from: before, to: after),
      arriving: [Sample.identifier("new"), Sample.identifier("note-free")],
    )

    let looks = motion.looks(at: 0.1)
    #expect(looks.rings.isEmpty)
    #expect(looks.changing.isEmpty)
    #expect(try looks.arriving[Sample.identifier("note-free")] != nil)
    #expect(abs(motion.duration - 0.25) < 0.000001)
  }
}
