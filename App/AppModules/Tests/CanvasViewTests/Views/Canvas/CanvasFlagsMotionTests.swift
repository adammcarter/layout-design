import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A flag moves only while it has somewhere to go: a run plays it from where it is drawn and ends
/// once every flag is at rest, a still flag plays nothing, and a canvas nobody sees brings the
/// flags to rest at once.
@MainActor
struct CanvasFlagsMotionTests {
  private static func scene() throws -> DiagramScene {
    let shapes = try ["a", "b"].enumerated().map { index, name in
      try SceneShape(
        id: ItemIdentifier(validating: name),
        form: .rectangle,
        frame: Rect(x: Double(index) * 300, y: 0, width: 100, height: 40),
        cornerRadius: 0,
        fill: nil,
        outline: DiagramStroke(
          color: DiagramColor(red: 0, green: 0, blue: 0, opacity: 1),
          width: 1,
          pattern: .solid,
        ),
        hasBase: false,
        icon: nil,
        texts: [],
        badge: nil,
      )
    }
    return DiagramScene(
      shapes: shapes,
      connectors: [],
      notes: [],
      bounds: Rect(x: 0, y: 0, width: 400, height: 40),
    )
  }

  private static func flag(
    on item: String,
    name: String = "Claude Code",
  ) throws -> AgentFlag {
    try AgentFlag(
      agent: "agent-1",
      name: name,
      color: .purple,
      items: [ItemIdentifier(validating: item)],
    )
  }

  /// A canvas with a hand playing its flags, and the count of runs handed to it.
  private struct Stage {
    let view: CanvasScrollView
    let hand: GlideHand
    let runs: Box
  }

  private static func stage(lessMotion: Bool = false) throws -> Stage {
    let view = try CanvasScrollView(scene: scene())
    view.prefersLessMotion = {
      lessMotion
    }
    let hand = GlideHand()
    let runs = Box()
    view.flagPlaying.player = { moveTo, end in
      runs.count += 1
      hand.take(moveTo: moveTo, end: end)
    }
    return Stage(view: view, hand: hand, runs: runs)
  }

  @MainActor
  final class Box {
    var count = 0
  }

  @Test
  func `a flag moving plays until it is at rest, then nothing more`() throws {
    let stage = try Self.stage()
    let (view, hand, runs) = (stage.view, stage.hand, stage.runs)

    view.drawing.flags = try [Self.flag(on: "a")]
    hand.move(to: 0.1)
    let fadingIn = view.drawing.flagMotion.isMoving
    hand.move(to: CGFloat(FlagMotion.appearTime))
    hand.end()

    #expect(runs.count == 1)
    #expect(fadingIn)
    #expect(!view.drawing.flagMotion.isMoving)
    #expect(view.flagPlaying.link == nil)
  }

  @Test(arguments: [false, true])
  func `a still flag, or a new name on the same items, plays nothing`(renamed: Bool) throws {
    let stage = try Self.stage()
    let (view, hand, runs) = (stage.view, stage.hand, stage.runs)
    view.drawing.flags = try [Self.flag(on: "a")]
    hand.move(to: CGFloat(FlagMotion.appearTime))
    hand.end()

    view.drawing.flags = try [Self.flag(on: "a", name: renamed ? "Other" : "Claude Code")]

    #expect(runs.count == 1)
    #expect(!view.drawing.flagMotion.isMoving)
  }

  @Test
  func `a new target part way starts a new run from where the flag is drawn`() throws {
    let stage = try Self.stage()
    let (view, hand, runs) = (stage.view, stage.hand, stage.runs)
    view.drawing.flags = try [Self.flag(on: "a")]
    hand.move(to: CGFloat(FlagMotion.appearTime))
    hand.end()

    view.drawing.flags = try [Self.flag(on: "b")]
    hand.move(to: 0.1)
    let before = view.drawing.flagAreasNow
    view.drawing.flags = try [Self.flag(on: "a")]
    let after = view.drawing.flagAreasNow
    hand.move(to: CGFloat(FlagMotion.travelTime))

    #expect(runs.count == 3)
    #expect(before == after)
    #expect(!view.drawing.flagMotion.isMoving)
  }

  @Test(arguments: [false, true])
  func `a flag glides, or only fades with Reduce Motion`(lessMotion: Bool) throws {
    let stage = try Self.stage(lessMotion: lessMotion)
    let (view, hand) = (stage.view, stage.hand)
    view.drawing.flags = try [Self.flag(on: "a")]
    hand.move(to: CGFloat(FlagMotion.appearTime))
    hand.end()
    let atA = view.drawing.flagAreasNow

    view.drawing.flags = try [Self.flag(on: "b")]
    hand.move(to: 0.15)
    let atB = try Self.stage().view
    atB.drawing.flags = try [Self.flag(on: "b")]
    atB.drawing.settleFlags()
    let ends = Set(atA + atB.drawing.flagAreasNow)

    #expect(view.drawing.flagAreasNow.allSatisfy(ends.contains) == lessMotion)
  }

  @Test
  func `where nobody sees the canvas the flags come to rest at once`() throws {
    let view = try CanvasScrollView(scene: Self.scene())

    view.drawing.flags = try [Self.flag(on: "a")]

    #expect(!view.drawing.flagMotion.isMoving)
    #expect(view.flagPlaying.link == nil)
  }
}
