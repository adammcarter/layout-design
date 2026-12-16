import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A change's motion starts its clock from the first drawing of its start, not from the moment it
/// lands: the player is asked to play once that picture has been drawn, and only once. A window
/// nobody can see draws nothing, so there the motion ends at once. Drawn here by hand, with
/// `drawFrame()`, in a window that is never shown.
@MainActor
struct CanvasFirstDrawTests {
  /// A stage that draws only when told, and a count of the times its arrival player is asked to
  /// play.
  private static func stage(seesWindow: Bool = true) throws -> (ArrivalStage, () -> Int) {
    let stage = try ArrivalStage(drawsAtOnce: false, seesWindow: seesWindow)
    var asked = 0
    let hand = stage.arrival
    stage.view.arrivalPlayer = { moveTo, end in
      asked += 1
      hand.take(moveTo: moveTo, end: end)
    }
    return (stage, {
      asked
    })
  }

  /// The boxes with `new` added at the point.
  private static func adding(at point: Point = Point(x: 500, y: 100)) throws -> Diagram {
    try ArrivalStage.diagram(adding: ["new": point])
  }

  @Test
  func `the player is not asked to play until the motion's start has been drawn`() throws {
    let (stage, asked) = try Self.stage()

    try stage.view.land(from: ArrivalStage.diagram(), to: Self.adding(), number: 1)
    stage.glide.end()

    #expect(asked() == 0)
    #expect(try stage.look(of: "new")?.opacity == 0)
    stage.view.drawing.drawFrame()
    #expect(asked() == 1)
    stage.close()
  }

  @Test(arguments: [1, 2, 5])
  func `drawn again, the motion plays on where it is and the player is asked only once`(
    draws: Int,
  ) throws {
    let (stage, asked) = try Self.stage()
    try stage.view.land(from: ArrivalStage.diagram(), to: Self.adding(), number: 1)
    stage.glide.end()
    stage.view.drawing.drawFrame()
    stage.arrival.move(to: 0.125)
    let along = try stage.look(of: "new")

    for _ in 0 ..< draws {
      stage.view.drawing.drawFrame()
    }

    #expect(asked() == 1)
    #expect(try stage.look(of: "new") == along)
    #expect(along?.opacity != 0)
    stage.close()
  }

  @Test
  func `after a reveal glide, the motion waits for its start to be drawn again`() throws {
    let (stage, asked) = try Self.stage()
    stage.view.following = .person
    try stage.view.land(
      from: ArrivalStage.diagram(),
      to: Self.adding(at: Point(x: 1500, y: 0)),
      number: 1,
    )
    try #require(stage.view.isGliding)
    stage.view.drawing.drawFrame()
    #expect(asked() == 0)

    stage.glide.end()

    #expect(asked() == 0)
    #expect(try stage.look(of: "new")?.opacity == 0)
    stage.view.drawing.drawFrame()
    #expect(asked() == 1)
    stage.close()
  }

  @Test
  func `a change that waited plays only once its own start has been drawn`() throws {
    let (stage, asked) = try Self.stage()
    let first = try Self.adding()
    let second = try ArrivalStage.diagram(adding: [
      "new": Point(x: 500, y: 100),
      "more": Point(x: 500, y: 300),
    ])
    try stage.view.land(from: ArrivalStage.diagram(), to: first, number: 1)
    stage.glide.end()
    stage.view.drawing.drawFrame()
    stage.view.land(from: first, to: second, number: 2)

    stage.arrival.end()

    #expect(stage.draws("more"))
    #expect(try stage.look(of: "more")?.opacity == 0)
    #expect(asked() == 1)
    stage.glide.end()
    stage.view.drawing.drawFrame()
    #expect(asked() == 2)
    stage.close()
  }

  @Test
  func `in a window nobody can see, a motion ends at once and nothing waits behind it`(
  ) throws {
    let (stage, asked) = try Self.stage(seesWindow: false)
    let first = try Self.adding()
    let second = try ArrivalStage.diagram(adding: [
      "new": Point(x: 500, y: 100),
      "more": Point(x: 500, y: 300),
    ])
    let removing = try second.applying([.remove(ItemIdentifier(validating: "c"))])

    let firstScene = try stage.view.land(from: ArrivalStage.diagram(), to: first, number: 1)

    #expect(stage.view.scene == firstScene)
    #expect(stage.looks.isEmpty)
    #expect(stage.view.motions.isEmpty)
    stage.view.land(from: first, to: second, number: 2)
    let last = stage.view.land(from: second, to: removing, number: 3)
    #expect(stage.view.scene == last)
    #expect(stage.looks.isEmpty)
    #expect(stage.leavingLooks.isEmpty)
    #expect(stage.view.motions.isEmpty)
    stage.view.drawing.drawFrame()
    #expect(asked() == 0)
    stage.close()
  }

  @Test
  func `a window hidden before the start is drawn ends the motion and lets the waiting go`(
  ) throws {
    let (stage, asked) = try Self.stage()
    let first = try Self.adding()
    let second = try ArrivalStage.diagram(adding: [
      "new": Point(x: 500, y: 100),
      "more": Point(x: 500, y: 300),
    ])
    try stage.view.land(from: ArrivalStage.diagram(), to: first, number: 1)
    stage.glide.end()
    let last = stage.view.land(from: first, to: second, number: 2)
    NotificationCenter.default.post(
      name: NSWindow.didChangeOcclusionStateNotification,
      object: stage.window,
    )
    try #require(try stage.look(of: "new")?.opacity == 0)

    stage.view.isWindowSeen = { _ in
      false
    }
    NotificationCenter.default.post(
      name: NSWindow.didChangeOcclusionStateNotification,
      object: stage.window,
    )

    #expect(stage.view.scene == last)
    #expect(stage.looks.isEmpty)
    #expect(stage.view.motions.isEmpty)
    stage.view.drawing.drawFrame()
    #expect(asked() == 0)
    stage.close()
  }

  @Test
  func `a scene of the person's own before the start is drawn shows at once and plays nothing`(
  ) throws {
    let (stage, asked) = try Self.stage()
    let after = try Self.adding()
    try stage.view.land(from: ArrivalStage.diagram(), to: after, number: 1)
    let own = try DiagramScene(diagram: after, measurer: CoreTextMeasurer())
      .selecting([ItemIdentifier(validating: "a")])

    stage.view.scene = own

    #expect(stage.looks.isEmpty)
    stage.view.drawing.drawFrame()
    #expect(asked() == 0)
    stage.close()
  }
}
