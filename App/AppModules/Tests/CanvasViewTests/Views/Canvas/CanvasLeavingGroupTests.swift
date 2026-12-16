import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A group taken away while its members stay leaves without veiling them: each member is drawn
/// at every moment of the leave as plainly painting the scene after draws it.
@MainActor
struct CanvasLeavingGroupTests {
  typealias Stage = ArrivalStage
  typealias Pixels = RedrawStage

  /// The boxes, with `a` and `b` in a group `g` when asked.
  static func diagram(grouped: Bool) throws -> Diagram {
    let boxes = try Stage.diagram()
    guard grouped else {
      return boxes
    }

    var group = try #require(boxes.shapes.first { $0.id.rawValue == "c" })
    group.id = try ItemIdentifier(validating: "g")
    group.title = "Group"
    group.form = .frame
    group.size = nil
    group.position = nil
    group.fill = DiagramColor(red: 0, green: 0, blue: 1, opacity: 0.5)
    let grouped = boxes.shapes.filter { shape in
      ["a", "b"].contains(shape.id.rawValue)
    }
    let members = grouped.map { shape in
      var shape = shape
      shape.container = group.id
      return DiagramEdit.changeShape(shape)
    }
    return try boxes.applying([.addShape(group)] + members)
  }

  @Test(arguments: [0, 0.05, 0.1, 0.15, 0.2, 0.25])
  func `a group taken away never veils the members that stay`(seconds: Double) throws {
    let before = try Self.diagram(grouped: true)
    let after = try Self.diagram(grouped: false)
    try #require(DiagramDifference(from: before, to: after).shapes.removed
      .map(\.id.rawValue) == ["g"])
    let stage = try Stage(before)
    stage.view.land(from: before, to: after, number: 1)
    stage.glide.end()
    let plain = try Pixels.picture(of: Stage(after))
    try #require(stage.view.arrival?.motion.isRedraw == false)

    stage.arrival.move(to: seconds)

    let shown = try Pixels.picture(of: stage)
    let group = try Pixels.onCanvas(
      "g",
      in: DiagramScene(diagram: before, measurer: CoreTextMeasurer()),
      of: stage,
    )
    let between = try Pixels.onCanvas("a", in: stage.view.scene, of: stage)
    let open = CGRect(x: between.maxX + 40, y: between.midY - 4, width: 12, height: 8)
    try #require(group.contains(open))
    let fading = try Pixels.differing(shown, plain, in: open, of: stage)
    #expect((fading > 0) == (seconds < 0.2), "the frame at \(seconds)")
    for name in ["a", "b"] {
      let box = try Pixels.onCanvas(name, in: stage.view.scene, of: stage)
      let fill = CGRect(x: box.minX + 6, y: box.midY - 4, width: 12, height: 8)
      #expect(try Pixels.differing(shown, plain, in: fill, of: stage) == 0, "\(name) at \(seconds)")
    }
    stage.close()
  }

  /// The boxes with `a` in a group `i`, itself with `b` in an opaque group `o`; with `i`
  /// taken away when asked, `a` then in `o`.
  static func nested(removingInner: Bool) throws -> Diagram {
    let boxes = try Stage.diagram()
    let model = try #require(boxes.shapes.first { shape in
      shape.id.rawValue == "c"
    })
    var outer = model
    outer.id = try ItemIdentifier(validating: "o")
    outer.title = "Outer"
    outer.form = .frame
    outer.size = nil
    outer.position = nil
    outer.fill = DiagramColor(red: 0.8, green: 0.8, blue: 0.8, opacity: 1)
    var inner = outer
    inner.id = try ItemIdentifier(validating: "i")
    inner.title = "Inner"
    inner.fill = DiagramColor(red: 0, green: 0, blue: 1, opacity: 1)
    inner.container = outer.id
    let edits = boxes.shapes.filter { shape in
      ["a", "b"].contains(shape.id.rawValue)
    }
    .map { shape in
      var shape = shape
      shape.container = shape.id.rawValue == "a" && !removingInner ? inner.id : outer.id
      return DiagramEdit.changeShape(shape)
    }
    let groups = removingInner ? [outer] : [outer, inner]
    return try boxes.applying(groups.map(DiagramEdit.addShape) + edits)
  }

  @Test(arguments: [0.05, 0.1, 0.15])
  func `a group taken away from inside a group that stays shows over it as it fades`(
    seconds: Double,
  ) throws {
    let before = try Self.nested(removingInner: false)
    let after = try Self.nested(removingInner: true)
    let stage = try Stage(before)
    stage.view.following = .person
    stage.view.land(from: before, to: after, number: 1)
    stage.glide.end()
    let plain = try Pixels.picture(of: Stage(after))
    try #require(stage.view.arrival?.motion.isRedraw == false)
    let inner = try Pixels.onCanvas(
      "i",
      in: DiagramScene(diagram: before, measurer: CoreTextMeasurer()),
      of: stage,
    )
    let member = try Pixels.onCanvas("a", in: stage.view.scene, of: stage)
    let open = CGRect(x: inner.minX + 4, y: member.maxY + 4, width: 8, height: 4)
    try #require(inner.contains(open))

    stage.arrival.move(to: seconds)

    let shown = try Pixels.picture(of: stage)
    let pixels = Pixels.pixelRect(open, of: stage, in: shown)
    let rgba = try Pixels.pixel(shown, x: Int(pixels.midX), y: Int(pixels.midY))
    // The inner group's blue fill, fading, over the outer group's grey.
    #expect(rgba[2] - rgba[0] > 40, "\(rgba)")
    #expect(try Pixels.differing(shown, plain, in: open, of: stage) > 0)
    stage.close()
  }
}
