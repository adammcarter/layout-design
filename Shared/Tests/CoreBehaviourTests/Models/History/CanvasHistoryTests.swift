import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasHistoryTests {
  /// Boxes `a`, `b` and `c` with no saved place.
  private static func diagram() throws -> Diagram {
    try Diagram(
      title: "History",
      direction: .down,
      shapes: ["a", "b", "c"].map { name in
        try Sample.shape(name)
      },
      connectors: [],
      notes: [],
    )
  }

  /// The batch a drop of `a` to the step's place saves, pinning `b` where it was.
  private static func drop(_ step: Int) throws -> [DiagramEdit] {
    try [
      .move(
        Sample.identifier("a"),
        to: DiagramPosition(point: Point(x: Double(step) * 10, y: 5), isPlacedByPerson: true),
      ),
      .move(
        Sample.identifier("b"),
        to: DiagramPosition(point: Point(x: 0, y: 80), isPlacedByPerson: false),
      ),
    ]
  }

  /// The diagrams after each of the drops, the first one before any.
  private static func diagrams(after count: Int) throws -> [Diagram] {
    var diagrams = try [diagram()]
    for step in 1 ... count {
      try diagrams.append(#require(diagrams.last).applying(drop(step)))
    }
    return diagrams
  }

  /// A history holding each drop, made on the diagram before it.
  private static func history(of diagrams: [Diagram]) throws -> CanvasHistory {
    var history = CanvasHistory()
    for step in diagrams.indices.dropFirst() {
      try history.record(drop(step), on: diagrams[step - 1], as: .move)
    }
    return history
  }

  /// Takes one step back on the diagram and confirms it, giving the diagram after.
  private static func undo(
    _ history: inout CanvasHistory,
    on current: Diagram,
  ) throws -> Diagram {
    let handed = history.undo()
    let after = try #require(handed).applied(to: current)
    history.confirm()
    return after
  }

  /// Takes one step forward on the diagram and confirms it, giving the diagram after.
  private static func redo(
    _ history: inout CanvasHistory,
    on current: Diagram,
  ) throws -> Diagram {
    let handed = history.redo()
    let after = try #require(handed).applied(to: current)
    history.confirm()
    return after
  }

  @Test
  func `a new history has nothing to undo or redo`() {
    var history = CanvasHistory()

    #expect(history.undoName == nil)
    #expect(history.redoName == nil)
    #expect(history.undo() == nil)
    #expect(history.redo() == nil)
  }

  @Test
  func `one step undoes to exactly its reverse and redoes to the diagram after it`() throws {
    let diagrams = try Self.diagrams(after: 1)
    var history = try Self.history(of: diagrams)
    #expect(history.undoName == .move)
    #expect(history.redoName == nil)

    let handedBack = history.undo()
    let undoing = try #require(handedBack)
    let reversing = try diagrams[0].reversing(Self.drop(1))
    let reversed = try #require(reversing)
    #expect(undoing == .edits(reversed))
    #expect(try undoing.applied(to: diagrams[1]) == diagrams[0])
    history.confirm()
    #expect(history.undoName == nil)
    #expect(history.redoName == .move)

    let handedForward = history.redo()
    let redoing = try #require(handedForward)
    #expect(try redoing.applied(to: diagrams[0]) == diagrams[1])
    history.confirm()
    #expect(history.undoName == .move)
    #expect(history.redoName == nil)
  }

  @Test
  func `steps undo newest first and redo oldest first`() throws {
    let diagrams = try Self.diagrams(after: 3)
    var history = try Self.history(of: diagrams)
    var current = diagrams[3]

    for expected in diagrams.dropLast().reversed() {
      current = try Self.undo(&history, on: current)
      #expect(current == expected)
    }
    #expect(history.undo() == nil)
    for expected in diagrams.dropFirst() {
      current = try Self.redo(&history, on: current)
      #expect(current == expected)
    }

    #expect(history.redo() == nil)
    #expect(history.undoName == .move)
  }

  @Test
  func `a step recorded after an undo clears what could be redone`() throws {
    let diagrams = try Self.diagrams(after: 2)
    var history = try Self.history(of: diagrams)
    let current = try Self.undo(&history, on: diagrams[2])
    #expect(history.redoName == .move)

    try history.record(Self.drop(7), on: current, as: .move)

    #expect(history.redoName == nil)
    #expect(history.redo() == nil)
    #expect(history.undoName == .move)
  }

  @Test
  func `a refused undo drops it and every older step, and keeps what could be redone`(
  ) throws {
    let diagrams = try Self.diagrams(after: 3)
    var history = try Self.history(of: diagrams)
    let current = try Self.undo(&history, on: diagrams[3])

    let handed = history.undo()
    try #require(handed != nil)
    history.reject()

    #expect(history.undoName == nil)
    #expect(history.undo() == nil)
    #expect(try Self.redo(&history, on: current) == diagrams[3])
  }

  @Test
  func `a refused redo drops it and every older step, and keeps what could be undone`(
  ) throws {
    let diagrams = try Self.diagrams(after: 3)
    var history = try Self.history(of: diagrams)
    var current = try Self.undo(&history, on: diagrams[3])
    current = try Self.undo(&history, on: current)

    let handed = history.redo()
    try #require(handed != nil)
    history.reject()

    #expect(history.redoName == nil)
    #expect(history.redo() == nil)
    #expect(try Self.undo(&history, on: current) == diagrams[0])
  }

  @Test
  func `a confirm or a reject with nothing handed out changes nothing`() throws {
    let diagrams = try Self.diagrams(after: 2)
    let recorded = try Self.history(of: diagrams)
    var history = recorded

    history.confirm()
    history.reject()

    #expect(history == recorded)
  }

  @Test
  func `a batch that cannot be reversed clears both stacks`() throws {
    let diagrams = try Self.diagrams(after: 3)
    var history = try Self.history(of: diagrams)
    let current = try Self.undo(&history, on: diagrams[3])
    let edits: [DiagramEdit] = try [.move(Sample.identifier("gone"), to: nil)]

    history.record(edits, on: current, as: .move)

    #expect(history.undoName == nil)
    #expect(history.redoName == nil)
    #expect(history.undo() == nil)
  }

  @Test
  func `a confirmed step moves across as it is, and redo hands out exactly what was applied`(
  ) throws {
    let diagrams = try Self.diagrams(after: 2)
    var history = try Self.history(of: diagrams)

    let handed = history.undo()
    try #require(handed != nil)
    history.confirm()

    #expect(history.undoName == .move)
    #expect(history.redoName == .move)
    #expect(try history.redo() == .edits(Self.drop(2)))
  }

  /// The batch a step of the name saves on `diagram()`: a drop of `a`, a resize of `a`, or
  /// an arrow from `a` to `b` with every box pinned where it was.
  private static func batch(named name: CanvasHistory.StepName) throws -> [DiagramEdit] {
    let pins = try ["a", "b", "c"].enumerated().map { index, box in
      try DiagramEdit.move(
        Sample.identifier(box),
        to: DiagramPosition(point: Point(x: Double(index) * 150, y: 0), isPlacedByPerson: false),
      )
    }
    switch name {
    case .move:
      return try drop(1)
    case .resize:
      return try [.resize(Sample.identifier("a"), to: Size(width: 160, height: 90))] + pins
    case .connect:
      return try [.addConnector(Sample.connector("a--b", from: "a", to: "b"))] + pins
    case .typing, .changeKind, .changeStatus:
      return try [.changeShape(Sample.shape("a", title: "Typed"))] + pins
    case .delete, .cut:
      return try [.remove(Sample.identifier("c"))] + pins.dropLast()
    case .paste, .insert:
      return try [.addShape(Sample.shape("abc", at: Point(x: 20, y: 20)))] + pins
    case .bringToFront, .sendToBack:
      return try [.reorder(Sample.identifier("c"), place: 0)] + pins
    case .align, .distribute, .tidyUp, .outsideChange:
      return try drop(1)
    case .group:
      return try [
        .insertShape(Sample.shape("group", form: .frame), place: 0),
        .changeShape(Sample.shape("a", container: "group")),
      ] + pins
    case .ungroup:
      return try [.remove(Sample.identifier("c"))] + pins.dropLast()
    }
  }

  @Test(
    arguments: [
      CanvasHistory.StepName.move,
      .resize,
      .connect,
      .typing,
      .delete,
      .paste,
      .cut,
      .insert,
      .bringToFront,
      .sendToBack,
      .align,
      .distribute,
      .group,
      .ungroup,
      .tidyUp,
      .changeKind,
      .changeStatus,
    ],
  )
  func `redo hands out exactly the edits that were applied, for a move, a resize and a connect`(
    name: CanvasHistory.StepName,
  ) throws {
    let before = try Self.diagram()
    let edits = try Self.batch(named: name)
    let after = try before.applying(edits)
    var history = CanvasHistory()
    history.record(edits, on: before, as: name)
    #expect(history.undoName == name)
    #expect(try Self.undo(&history, on: after) == before)

    let handed = history.redo()

    #expect(handed == .edits(edits))
    #expect(history.redoName == name)
    history.confirm()
    #expect(history.undoName == name)
    #expect(history.redoName == nil)
  }

  @Test
  func `an undone connect is redone, and the step before it can still be undone after`(
  ) throws {
    let before = try Self.diagram()
    let moved = try before.applying(Self.drop(1))
    let connect = try Self.batch(named: .connect)
    let connected = try moved.applying(connect)
    var history = CanvasHistory()
    try history.record(Self.drop(1), on: before, as: .move)
    history.record(connect, on: moved, as: .connect)

    #expect(try Self.undo(&history, on: connected) == moved)
    #expect(try Self.redo(&history, on: moved) == connected)
    #expect(try Self.undo(&history, on: connected) == moved)
    #expect(history.undoName == .move)
    #expect(try Self.undo(&history, on: moved) == before)
    #expect(history.undoName == nil)
    #expect(history.redoName == .move)
  }

  @Test
  func `the hundred and first step drops the oldest`() throws {
    let diagrams = try Self.diagrams(after: 101)
    var history = try Self.history(of: diagrams)
    var current = diagrams[101]

    for _ in 1 ... 100 {
      current = try Self.undo(&history, on: current)
    }

    #expect(current == diagrams[1])
    #expect(history.undoName == nil)
    #expect(history.undo() == nil)
  }
}
