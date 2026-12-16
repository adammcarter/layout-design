import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// With no arrival player set, as in the app, a display link of the canvas plays a change's
/// motion: made once the motion's start has been drawn, it shows each frame the motion at that
/// frame's target time less the time the start was shown, and is stopped the moment the motion
/// ends, however it ends. The link here never ticks by itself, for the window is never shown: a
/// test hands it each frame's times.
@MainActor
struct CanvasMotionLinkTests {
  /// How a canvas can stop being seen while its motion plays.
  enum Unseen: CaseIterable, CustomTestStringConvertible {
    /// Its window is hidden, in the Dock or wholly covered.
    case windowNotSeen
    /// The canvas itself is hidden.
    case hidden
    /// The canvas has left its window.
    case leftWindow

    var testDescription: String {
      switch self {
      case .windowNotSeen:
        "its window is not seen"
      case .hidden:
        "it is hidden"
      case .leftWindow:
        "it leaves its window"
      }
    }
  }

  /// When the first frame's start is shown, as the link reports it.
  static let shown = 100.0

  /// A stage with no arrival player, as in the app.
  private static func stage(
    drawsAtOnce: Bool = true,
    lessMotion: Bool = false,
  ) throws -> ArrivalStage {
    let stage = try ArrivalStage(lessMotion: lessMotion, drawsAtOnce: drawsAtOnce)
    stage.view.arrivalPlayer = nil
    return stage
  }

  /// The boxes with `new` added.
  private static func adding() throws -> Diagram {
    try ArrivalStage.diagram(adding: ["new": Point(x: 500, y: 100)])
  }

  /// The boxes with `new` and `more` added.
  private static func addingMore() throws -> Diagram {
    try ArrivalStage.diagram(adding: [
      "new": Point(x: 500, y: 100),
      "more": Point(x: 500, y: 300),
    ])
  }

  /// Lands `new` on the stage and lets its glide end, so its motion plays.
  private static func landNew(on stage: ArrivalStage) throws {
    try stage.view.land(from: ArrivalStage.diagram(), to: adding(), number: 1)
    stage.glide.end()
  }

  @Test
  func `a link is made only once the motion's start has been drawn, and runs`() throws {
    let stage = try Self.stage(drawsAtOnce: false)
    try Self.landNew(on: stage)
    #expect(stage.view.motionLink == nil)

    stage.view.drawing.drawFrame()

    let link = try #require(stage.view.motionLink)
    #expect(link.isRunning)
    stage.close()
  }

  @Test(arguments: [60.0, 120.0])
  func `the first frame shows the motion one frame along from when its start was shown`(
    framesPerSecond: Double,
  ) throws {
    let stage = try Self.stage()
    try Self.landNew(on: stage)
    let link = try #require(stage.view.motionLink)
    let frame = 1 / framesPerSecond

    link.tick(shownAt: Self.shown, target: Self.shown + frame)

    #expect(abs(Double(stage.view.motionSeconds) - frame) < 0.000_000_001)
    let motion = try #require(stage.view.arrival?.motion)
    let new = try ItemIdentifier(validating: "new")
    let shownLook = try #require(try stage.look(of: "new"))
    let expected = try #require(motion.looks(at: frame).arriving[new])
    #expect(abs(shownLook.opacity - expected.opacity) < 0.000_001)
    #expect(abs(shownLook.scale - expected.scale) < 0.000_001)
    #expect(shownLook.opacity > 0)
    stage.close()
  }

  @Test
  func `a late frame shows the motion where it should be by then, counted from the start`(
  ) throws {
    let stage = try Self.stage()
    try Self.landNew(on: stage)
    let link = try #require(stage.view.motionLink)
    link.tick(shownAt: Self.shown, target: Self.shown + 1.0 / 60)

    link.tick(shownAt: Self.shown + 4.0 / 60, target: Self.shown + 5.0 / 60)

    #expect(abs(Double(stage.view.motionSeconds) - 5.0 / 60) < 0.000_000_001)
    #expect(link.isRunning)
    stage.close()
  }

  @Test(arguments: [0.0, 0.25])
  func `at its end the motion shows in full, its link stops and the change waiting plays once`(
    pastEnd: Double,
  ) throws {
    let stage = try Self.stage()
    let first = try Self.adding()
    try stage.view.land(from: ArrivalStage.diagram(), to: first, number: 1)
    stage.glide.end()
    let link = try #require(stage.view.motionLink)
    let duration = try #require(stage.view.arrival?.motion.duration)
    link.tick(shownAt: Self.shown, target: Self.shown + 1.0 / 60)
    try stage.view.land(from: first, to: Self.addingMore(), number: 2)

    link.tick(shownAt: Self.shown, target: Self.shown + duration + pastEnd)

    #expect(!link.isRunning)
    #expect(try stage.look(of: "new") == nil)
    #expect(try stage.look(of: "more")?.opacity == 0)
    #expect(stage.view.motionLink !== link)
    stage.glide.end()
    let next = try #require(stage.view.motionLink)
    #expect(next.isRunning)
    link.tick(shownAt: Self.shown, target: Self.shown + duration + 1)
    #expect(stage.view.motionLink === next)
    #expect(next.isRunning)
    #expect(try stage.look(of: "more")?.opacity == 0)
    stage.close()
  }

  @Test
  func `a scene of the person's own while the motion plays stops its link`() throws {
    let stage = try Self.stage()
    try Self.landNew(on: stage)
    let link = try #require(stage.view.motionLink)
    link.tick(shownAt: Self.shown, target: Self.shown + 1.0 / 60)
    let own = try DiagramScene(diagram: Self.adding(), measurer: CoreTextMeasurer())
      .selecting([ItemIdentifier(validating: "a")])

    stage.view.scene = own

    #expect(!link.isRunning)
    #expect(stage.view.motionLink == nil)
    #expect(stage.looks.isEmpty)
    stage.close()
  }

  @Test(arguments: Unseen.allCases)
  func `a canvas nobody sees any more ends its motion, stops its link and lets the waiting go`(
    unseen: Unseen,
  ) throws {
    let stage = try Self.stage()
    let first = try Self.adding()
    try stage.view.land(from: ArrivalStage.diagram(), to: first, number: 1)
    stage.glide.end()
    let link = try #require(stage.view.motionLink)
    link.tick(shownAt: Self.shown, target: Self.shown + 1.0 / 60)
    let last = try stage.view.land(from: first, to: Self.addingMore(), number: 2)

    switch unseen {
    case .windowNotSeen:
      stage.view.isWindowSeen = { _ in
        false
      }
      NotificationCenter.default.post(
        name: NSWindow.didChangeOcclusionStateNotification,
        object: stage.window,
      )
    case .hidden:
      stage.view.isHidden = true
    case .leftWindow:
      stage.window.contentView = NSView()
    }

    #expect(!link.isRunning)
    #expect(stage.view.motionLink == nil)
    #expect(stage.view.motions.isEmpty)
    #expect(stage.view.scene == last)
    #expect(stage.looks.isEmpty)
    #expect(stage.leavingLooks.isEmpty)
    stage.close()
  }

  @Test
  func `a link that has stopped is let go, so nothing is left running`() throws {
    let stage = try Self.stage()
    weak var released: MotionLink?

    try autoreleasepool {
      try Self.landNew(on: stage)
      let link = try #require(stage.view.motionLink)
      released = link
      link.tick(shownAt: Self.shown, target: Self.shown + 1000)
    }

    #expect(stage.view.motionLink == nil)
    #expect(released == nil)
    stage.close()
  }

  @Test
  func `a change with nothing to move makes no link`() throws {
    let stage = try Self.stage()
    let same = try ArrivalStage.diagram()

    stage.view.land(from: same, to: same, number: 1)
    stage.glide.end()

    #expect(stage.view.motionLink == nil)
    #expect(stage.view.motions.isEmpty)
    stage.close()
  }

  @Test
  func `with Reduce Motion on a link plays the change, with no glide first`() throws {
    let stage = try Self.stage(lessMotion: true)

    try stage.view.land(from: ArrivalStage.diagram(), to: Self.adding(), number: 1)

    #expect(!stage.glide.isHolding)
    let link = try #require(stage.view.motionLink)
    #expect(link.isRunning)
    #expect(!stage.view.motions.isEmpty)
    #expect(try stage.look(of: "new") == ItemLook(opacity: 0, scale: 1))
    stage.close()
  }
}
