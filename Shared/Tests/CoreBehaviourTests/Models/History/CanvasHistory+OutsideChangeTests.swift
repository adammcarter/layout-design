import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A change from outside is one step in the same list as the person's: the whole diagram before
/// it and the whole diagram after.
struct CanvasHistoryOutsideChangeTests {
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

  /// A drop of `a` to the step's place.
  private static func drop(_ step: Int) throws -> [DiagramEdit] {
    try [
      .move(
        Sample.identifier("a"),
        to: DiagramPosition(point: Point(x: Double(step) * 10, y: 5), isPlacedByPerson: true),
      ),
    ]
  }

  /// The diagram as another app saved it: a new title and `c` gone.
  private static func outside(_ shown: Diagram) throws -> Diagram {
    try shown.applying([.setTitle("Saved elsewhere"), .remove(Sample.identifier("c"))])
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

  /// Two drops of `a` and then a change from outside: the diagrams before and after each step,
  /// and the history holding them.
  private static func recorded() throws -> (diagrams: [Diagram], history: CanvasHistory) {
    let start = try diagram()
    let first = try start.applying(drop(1))
    let second = try first.applying(drop(2))
    let changed = try outside(second)
    var history = CanvasHistory()
    try history.record(drop(1), on: start, as: .move)
    try history.record(drop(2), on: first, as: .move)
    history.recordOutsideChange(from: second, to: changed)
    return ([start, first, second, changed], history)
  }

  @Test
  func `an outside change undoes to the whole diagram before it and redoes to the one after`(
  ) throws {
    var (diagrams, history) = try Self.recorded()
    #expect(history.undoName == .outsideChange)

    let handedBack = history.undo()
    #expect(handedBack == .diagram(diagrams[2]))
    history.confirm()
    #expect(history.redoName == .outsideChange)
    #expect(history.undoName == .move)

    let handedForward = history.redo()
    #expect(handedForward == .diagram(diagrams[3]))
    history.confirm()
    #expect(history.undoName == .outsideChange)
    #expect(history.redoName == nil)
  }

  @Test
  func `undo walks the outside change and then the person's steps, and redo walks forward`(
  ) throws {
    var (diagrams, history) = try Self.recorded()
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
  }

  @Test
  func `an outside change drops what could be redone, like any new step`() throws {
    let start = try Self.diagram()
    let first = try start.applying(Self.drop(1))
    let second = try first.applying(Self.drop(2))
    var history = CanvasHistory()
    try history.record(Self.drop(1), on: start, as: .move)
    try history.record(Self.drop(2), on: first, as: .move)
    let current = try Self.undo(&history, on: second)
    try #require(history.redoName == .move)

    try history.recordOutsideChange(from: current, to: Self.outside(current))

    #expect(history.redoName == nil)
    #expect(history.redo() == nil)
    #expect(history.undoNames == [.move, .outsideChange])
  }

  @Test
  func `the undo names are every step undo would take back, the oldest first`() throws {
    var (diagrams, history) = try Self.recorded()
    #expect(history.undoNames == [.move, .move, .outsideChange])

    _ = try Self.undo(&history, on: diagrams[3])

    #expect(history.undoNames == [.move, .move])
    #expect(CanvasHistory().undoNames.isEmpty)
  }

  @Test
  func `dropping redo keeps every step undo would take back`() throws {
    var (diagrams, history) = try Self.recorded()
    let current = try Self.undo(&history, on: diagrams[3])
    try #require(history.redoName == .outsideChange)

    history.dropRedo()

    #expect(history.redoName == nil)
    #expect(history.redo() == nil)
    #expect(history.undoNames == [.move, .move])
    #expect(try Self.undo(&history, on: current) == diagrams[1])
  }

  @Test
  func `an outside change counts toward the limit of a hundred steps`() throws {
    var diagrams = try [Self.diagram()]
    var history = CanvasHistory()
    for step in 1 ... 100 {
      let before = try #require(diagrams.last)
      try history.record(Self.drop(step), on: before, as: .move)
      try diagrams.append(before.applying(Self.drop(step)))
    }
    let shown = try #require(diagrams.last)
    let changed = try Self.outside(shown)

    history.recordOutsideChange(from: shown, to: changed)

    #expect(history.undoNames.count == 100)
    #expect(history.undoNames.first == .move)
    var current = changed
    for _ in 1 ... 100 {
      current = try Self.undo(&history, on: current)
    }
    #expect(current == diagrams[1])
    #expect(history.undo() == nil)
  }

  @Test
  func `a whole diagram is shown as it is, whatever the diagram shown was`() throws {
    let start = try Self.diagram()
    let changed = try Self.outside(start)
    let moved = try start.applying(Self.drop(3))

    #expect(try CanvasHistory.Change.diagram(changed).applied(to: moved) == changed)
    #expect(try CanvasHistory.Change.edits(Self.drop(3)).applied(to: start) == moved)
  }
}
