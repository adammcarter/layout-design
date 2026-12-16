import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Copying the selection only at rest, and selecting what a saved paste added.
struct CanvasSessionPastingTests {
  typealias Gesture = CanvasSessionDeletingTests.Gesture

  /// A session with the named items selected, one click each, Shift held after the first.
  private static func selecting(
    _ names: [String],
    of diagram: Diagram,
  ) throws -> CanvasSession {
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    for (index, name) in names.enumerated() {
      try session.click(
        at: TextSample.middle(of: name, in: scene),
        extending: index > 0,
        on: scene,
        of: diagram,
      )
    }
    return session
  }

  @Test
  func `at rest, the session copies what is selected`() throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    let session = try Self.selecting(["a", "b"], of: diagram)
    try #require(session.selection.count == 2)

    let fragment = session.copying(on: scene, of: diagram)

    #expect(session.isAtRest)
    #expect(fragment != nil)
    #expect(fragment == DiagramFragment(copying: session.selection, of: diagram, on: scene))
  }

  @Test
  func `with nothing selected, the session copies nothing`() throws {
    let diagram = try DragSample.noted()

    #expect(CanvasSession().copying(on: DragSample.scene(of: diagram), of: diagram) == nil)
    #expect(CanvasSession().isAtRest)
  }

  @Test(arguments: Gesture.allCases)
  func `nothing is copied, and the session is not at rest, while a gesture is under way`(
    gesture: Gesture,
  ) throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.selecting(["b"], of: diagram)
    let middle = try DragSample.middle(of: "b", in: scene)
    let away = DragSample.point(middle, movedBy: 30, 30)
    switch gesture {
    case .drag:
      session.drag(from: middle, through: [away], of: diagram)
    case .resize:
      try session.resize("b", from: .bottomRight, by: Point(x: 20, y: 20), of: diagram)
    case .link:
      try session.link(from: "b", through: [Point(x: -200, y: -200)], of: diagram)
    case .selectionBox:
      session.drag(
        from: Point(x: -500, y: -500),
        through: [Point(x: -480, y: -480)],
        extending: true,
        of: diagram,
      )
    case .textEdit:
      try session.doubleClick("b", of: diagram)
    case .dropAwaitingSave:
      session.drop(from: middle, through: [away], of: diagram)
      try #require(session.isAwaitingSave)
    }
    try #require(!session.selection.isEmpty)

    #expect(!session.isAtRest)
    #expect(session.copying(on: scene, of: diagram) == nil)
  }

  @Test
  func `after a saved paste the selection is exactly what it added`() throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.selecting(["a", "b", "c"], of: diagram)
    let fragment = try #require(session.copying(on: scene, of: diagram))
    let edits = fragment.pasting(into: diagram, on: scene, step: 1)
    try #require(edits.count > 6)
    try session.follow(diagram.applying(edits))

    session.pasted(edits)

    let names = ["abc", "abc-2", "abc-3", "abc--abc-2", "note-4", "note-5", "note-6"]
    #expect(try session.selection == Set(names.map { name in try Sample.identifier(name) }))
  }
}
