import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Shapes and connectors of the stored diagram changed to another look, as the selection bar's
/// Kind and Status do, saved in one batch with the pins that keep everything else where it was
/// drawn.
struct CanvasSessionChangingTests {
  /// The named shape of the diagram, given an ellipse's form, an icon and a badge.
  private static func restyled(
    _ name: String,
    in diagram: Diagram,
  ) throws -> DiagramShape {
    var shape = try #require(diagram.shapes.first { $0.id.rawValue == name })
    shape.form = .ellipse
    shape.icon = .cylinder
    shape.badge = Sample.badge
    return shape
  }

  @Test
  func `a changed shape is one change, then a pin for every shape and note with no saved place`(
  ) throws {
    let diagram = try LinkSample.boxes().applying([
      .addShape(Sample.shape("d")),
      .addNote(Sample.note("note-1", pinnedTo: "c")),
    ])
    let scene = DragSample.scene(of: diagram)
    let frameOfD = try DragSample.frame(of: "d", in: scene)
    let card = try #require(scene.notes.first?.frame)
    let changed = try Self.restyled("b", in: diagram)

    let edits = CanvasSession().changes(shapes: [changed], connectors: [], on: scene, of: diagram)

    #expect(try edits == [
      .changeShape(changed),
      DragSample.move("d", to: frameOfD.origin, byPerson: false),
      .move(
        Sample.identifier("note-1"),
        to: DiagramPosition(point: card.origin, isPlacedByPerson: false),
      ),
    ])
    #expect((try? diagram.applying(edits)) != nil)
  }

  @Test
  func `on a diagram never dragged, a change moves no other shape and no note`() throws {
    let diagram = try DragSample.arranged()
    let before = DragSample.scene(of: diagram)
    let changed = try Self.restyled("d", in: diagram)

    let after = try DragSample.scene(of: diagram.applying(
      CanvasSession().changes(shapes: [changed], connectors: [], on: before, of: diagram),
    ))

    var others = Sample.frames(in: before)
    var othersAfter = Sample.frames(in: after)
    for name in ["d", "outer"] {
      others[name] = nil
      othersAfter[name] = nil
    }
    #expect(othersAfter == others)
    #expect(after.notes.map(\.frame) == before.notes.map(\.frame))
    #expect(after.shapes.first { $0.id.rawValue == "d" }?.form == .ellipse)
  }

  @Test
  func `a shape as it is stored, or one the diagram does not have, changes nothing`() throws {
    let diagram = try LinkSample.boxes()
    let scene = DragSample.scene(of: diagram)
    let stored = try #require(diagram.shapes.first)
    var missing = stored
    missing.id = try Sample.identifier("gone")

    #expect(CanvasSession().changes(shapes: [stored], connectors: [], on: scene, of: diagram)
      .isEmpty)
    #expect(CanvasSession().changes(shapes: [missing], connectors: [], on: scene, of: diagram)
      .isEmpty)
  }

  @Test
  func `a change the diagram's rules refuse gives nothing`() throws {
    let diagram = try LinkSample.boxes()
    let scene = DragSample.scene(of: diagram)
    var refused = try #require(diagram.shapes.first)
    refused.container = try Sample.identifier("b")

    #expect(CanvasSession().changes(shapes: [refused], connectors: [], on: scene, of: diagram)
      .isEmpty)
  }

  @Test
  func `nothing is changed while a press, a drop's save or a text edit is under way`() throws {
    let diagram = try LinkSample.boxes()
    let scene = DragSample.scene(of: diagram)
    let changed = try Self.restyled("b", in: diagram)
    var pressing = CanvasSession()
    try pressing.handle(
      .pressed(point: DragSample.middle(of: "a", in: scene), slop: 3, extending: false),
      on: scene,
      of: diagram,
    )
    var editing = CanvasSession()
    try editing.beginTextEdit(of: Sample.identifier("a"), on: scene, of: diagram)
    var dropped = try LinkSample.session()
    try dropped.dropLink(from: "a", at: Point(x: 550, y: 150), of: diagram)
    try #require(dropped.isAwaitingSave)

    for session in [pressing, editing, dropped] {
      #expect(session.changes(shapes: [changed], connectors: [], on: scene, of: diagram).isEmpty)
    }
  }

  @Test
  func `several shapes and connectors are one batch, each that differs changed once, in order`(
  ) throws {
    let diagram = try LinkSample.boxes(
      connectors: [Sample.connector("a--b", from: "a", to: "b")],
    ).applying([.addShape(Sample.shape("d"))])
    let scene = DragSample.scene(of: diagram)
    let frameOfD = try DragSample.frame(of: "d", in: scene)
    let changedB = try Self.restyled("b", in: diagram)
    let unchangedA = try #require(diagram.shapes.first { $0.id.rawValue == "a" })
    var arrow = try #require(diagram.connectors.first)
    arrow.badge = Sample.badge

    let edits = CanvasSession().changes(
      shapes: [unchangedA, changedB],
      connectors: [arrow],
      on: scene,
      of: diagram,
    )

    #expect(try edits == [
      .changeShape(changedB),
      .changeConnector(arrow),
      DragSample.move("d", to: frameOfD.origin, byPerson: false),
    ])
  }

  @Test
  func `a connector the diagram does not have, or one as stored, changes nothing`() throws {
    let diagram = try LinkSample.boxes(connectors: [Sample.connector("a--b", from: "a", to: "b")])
    let scene = DragSample.scene(of: diagram)
    let stored = try #require(diagram.connectors.first)
    var missing = stored
    missing.id = try Sample.identifier("gone")

    #expect(CanvasSession().changes(shapes: [], connectors: [stored], on: scene, of: diagram)
      .isEmpty)
    #expect(CanvasSession().changes(shapes: [], connectors: [missing], on: scene, of: diagram)
      .isEmpty)
  }
}
