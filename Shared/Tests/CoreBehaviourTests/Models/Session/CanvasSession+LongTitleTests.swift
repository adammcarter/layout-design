import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionLongTitleTests {
  /// The rename the canvas was found to spill: 40 characters, wider than any box beside it.
  private static let longTitle = "Orders reconciliation and settlement svc"

  /// A box `hub` linked to three boxes `x`, `y` and `z`, nothing placed, so the scene's first
  /// layout puts the three in a row under it.
  private static func row() throws -> Diagram {
    try Diagram(
      title: "Row",
      direction: .down,
      shapes: [
        Sample.shape("hub"),
        Sample.shape("x"),
        Sample.shape("y"),
        Sample.shape("z"),
      ],
      connectors: [
        Sample.connector("hub--x", from: "hub", to: "x"),
        Sample.connector("hub--y", from: "hub", to: "y"),
        Sample.connector("hub--z", from: "hub", to: "z"),
      ],
      notes: [],
    )
  }

  @Test
  func `renaming a laid-out box to a long name never covers the boxes beside it`() throws {
    let diagram = try Self.row()
    let before = DragSample.scene(of: diagram)
    let boxes = before.shapes.filter { $0.form != .frame }
    let pairs = boxes.flatMap { box in
      boxes.filter { other in
        other.id != box.id && other.frame.center.y == box.frame.center.y
          && other.frame.minX >= box.frame.maxX
      }
      .map { other in (box: box, neighbour: other) }
    }
    let (target, neighbour) = try #require(pairs.min { first, second in
      first.neighbour.frame.minX - first.box.frame.maxX
        < second.neighbour.frame.minX - second.box.frame.maxX
    })
    let gap = neighbour.frame.minX - target.frame.maxX
    try #require(target.frame.size.width + gap < Double(Self.longTitle.count) * 7)
    var session = CanvasSession()
    session.doubleClick(at: target.frame.center, of: diagram)
    try #require(session.textEdit?.item == target.id)

    session.endTextEdit(.ended(text: Self.longTitle), on: diagram)

    let saved = try diagram.applying(session.edits(on: diagram))
    let after = DragSample.scene(of: saved)
    let renamed = try #require(after.shapes.first { $0.id == target.id })
    let covered = after.shapes.filter { shape in
      shape.id != target.id && shape.form != .frame && shape.frame.intersects(renamed.frame)
    }
    #expect(covered.map(\.id.rawValue) == [])
    #expect(renamed.texts.filter { $0.role == .title }.count == 2)
    #expect(saved.shapes.first { $0.id == target.id }?.title == Self.longTitle)
  }
}
