import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// A flag when the scene changes under it: an item it is on leaving fades its line out where it
/// was over 0.5 s, the tab gliding to the next bearer over 0.3 s; an item it names arriving fades
/// a line in over 0.2 s; items merely moving start nothing. A leaving flag is drawn beneath the
/// others.
struct FlagMotionSceneTests {
  private static func shape(
    _ name: String,
    x: Double,
    y: Double,
  ) throws -> SceneShape {
    try SceneSample.shape(name, frame: Rect(x: x, y: y, width: 100, height: 40))
  }

  /// Boxes a, at the top, and b, below it, with c to the side, less those left out.
  private static func scene(without left: Set<String> = []) throws -> DiagramScene {
    let shapes = try [
      shape("a", x: 0, y: 0),
      shape("b", x: 0, y: 200),
      shape("c", x: 400, y: 100),
    ]
    return SceneSample.scene(shapes.filter { shape in
      !left.contains(shape.id.rawValue)
    })
  }

  private static func flag(
    _ agent: String = "agent-1",
    on items: [String],
  ) throws -> AgentFlag {
    try AgentFlag(
      agent: agent,
      name: agent,
      color: .purple,
      items: Set(items.map { item in
        try ItemIdentifier(validating: item)
      }),
    )
  }

  private static func line(
    round item: String,
    in flags: [DrawnFlag],
  ) -> DrawnFlag.Line? {
    flags.flatMap(\.lines).first { line in
      line.item.rawValue == item
    }
  }

  private static func tabs(in flags: [DrawnFlag]) -> [DrawnFlag.Tab] {
    flags.flatMap(\.lines).compactMap(\.tab).filter { tab in
      tab.opacity > 0
    }
  }

  @Test(arguments: [0.0, 0.15, 0.25, 0.3, 0.5])
  func `an item leaving fades its line out where it was, the tab gliding to the next`(
    seconds: Double,
  ) throws {
    let flag = try Self.flag(on: ["a", "b"])
    let before = try Self.scene()
    let after = try Self.scene(without: ["a"])
    let resting = FlagMotion().drawn(toward: [flag], scene: before, zoom: 1)
    let settled = FlagMotion().drawn(toward: [flag], scene: after, zoom: 1)
    var motion = FlagMotion()

    motion.retarget(flags: [flag], from: before, to: after, zoom: 1, isReduced: false)
    motion.pass(seconds)
    let drawn = motion.drawn(toward: [flag], scene: after, zoom: 1)

    let fading = Self.line(round: "a", in: drawn)
    let was = try #require(Self.line(round: "a", in: resting))
    let opacity = 1 - TimingCurve.easeIn.value(at: seconds / FlagMotion.leaveTime)
    #expect(abs((fading?.opacity ?? 0) - opacity) < 1e-9)
    if let fading {
      #expect(fading.ring == was.ring)
    }
    let tabs = Self.tabs(in: drawn)
    let from = try #require(was.tab?.frame)
    let to = try #require(Self.line(round: "b", in: settled)?.tab?.frame)
    let part = TimingCurve.easeInEaseOut.value(at: min(seconds / FlagMotion.travelTime, 1))
    #expect(tabs.count == 1)
    #expect(abs((tabs.first?.frame.minY ?? 0) - (from.minY + (to.minY - from.minY) * part)) < 1e-6)
    #expect(Self.line(round: "b", in: drawn)?.opacity == 1)
    #expect(motion.isMoving == (seconds < FlagMotion.leaveTime))
  }

  @Test(arguments: [0.0, 0.25, 0.5])
  func `a flag's only item leaving fades the flag out where it was over 0.5 s`(
    seconds: Double,
  ) throws {
    let flag = try Self.flag(on: ["a"])
    let before = try Self.scene()
    let after = try Self.scene(without: ["a"])
    let was = try #require(FlagMotion().drawn(toward: [flag], scene: before, zoom: 1).first)
    var motion = FlagMotion()

    motion.retarget(flags: [flag], from: before, to: after, zoom: 1, isReduced: false)
    motion.pass(seconds)
    let line = motion.drawn(toward: [flag], scene: after, zoom: 1).first?.lines.first

    let opacity = 1 - TimingCurve.easeIn.value(at: seconds / FlagMotion.leaveTime)
    #expect(abs((line?.opacity ?? 0) - opacity) < 1e-9)
    if let line {
      #expect(line.ring == was.lines.first?.ring)
      #expect(line.tab?.frame == was.lines.first?.tab?.frame)
    }
  }

  @Test(arguments: [0.0, 0.1, 0.2])
  func `an item a flag names arriving fades its line in over 0.2 s`(seconds: Double) throws {
    let flag = try Self.flag(on: ["a", "c"])
    let before = try Self.scene(without: ["c"])
    let after = try Self.scene()
    var motion = FlagMotion()

    motion.retarget(flags: [flag], from: before, to: after, zoom: 1, isReduced: false)
    motion.pass(seconds)
    let drawn = motion.drawn(toward: [flag], scene: after, zoom: 1)

    let opacity = TimingCurve.easeOut.value(at: seconds / FlagMotion.appearTime)
    #expect(abs((Self.line(round: "c", in: drawn)?.opacity ?? 0) - opacity) < 1e-9)
    #expect(Self.line(round: "a", in: drawn)?.opacity == 1)
    #expect(Self.tabs(in: drawn).count == 1)
  }

  @Test
  func `items moving that no flag gains or loses start nothing`() throws {
    let flag = try Self.flag(on: ["a"])
    let before = try Self.scene()
    let after = try SceneSample.scene([
      Self.shape("a", x: 0, y: 0),
      Self.shape("b", x: 50, y: 250),
      Self.shape("c", x: 500, y: 100),
    ])
    var motion = FlagMotion()

    motion.retarget(flags: [flag], from: before, to: after, zoom: 1, isReduced: false)

    #expect(!motion.isMoving)
  }

  @Test
  func `a leaving flag is drawn beneath the flags that stay`() throws {
    let first = try Self.flag("agent-1", on: ["a"])
    let second = try Self.flag("agent-2", on: ["a"])
    let scene = try Self.scene()
    var motion = FlagMotion()

    motion.retarget(from: [first, second], to: [second], scene: scene, zoom: 1, isReduced: false)
    motion.pass(0.2)
    let drawn = motion.drawn(toward: [second], scene: scene, zoom: 1)

    #expect(drawn.map(\.agent) == ["agent-1", "agent-2"])
  }
}
