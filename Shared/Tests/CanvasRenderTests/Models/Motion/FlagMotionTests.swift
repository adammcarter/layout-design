import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// How an agent's flag moves: it fades in where it lands, glides to the next items with its tab
/// riding its line, fades out where it is when the agent leaves, picks up from where it is drawn
/// when its target changes part way, and only fades under Reduce Motion.
struct FlagMotionTests {
  /// Boxes a, b, c and d, an ellipse e and a group g with rounded corners.
  private static let scene: DiagramScene = {
    let shapes = try? [
      SceneSample.shape("a", frame: Rect(x: 0, y: 0, width: 100, height: 40)),
      SceneSample.shape("b", frame: Rect(x: 300, y: 200, width: 100, height: 40)),
      SceneSample.shape("c", frame: Rect(x: 0, y: 100, width: 100, height: 40)),
      SceneSample.shape("d", frame: Rect(x: 300, y: 700, width: 100, height: 40)),
      SceneSample.shape("e", form: .ellipse, frame: Rect(x: 500, y: 0, width: 80, height: 80)),
      SceneShape(
        id: ItemIdentifier(validating: "g"),
        form: .frame,
        frame: Rect(x: 200, y: 400, width: 300, height: 200),
        cornerRadius: 12,
        fill: nil,
        outline: DiagramStroke(color: SceneSample.clear, width: 0, pattern: .solid),
        hasBase: false,
        icon: nil,
        texts: [],
        badge: nil,
      ),
    ]
    return SceneSample.scene(shapes ?? [])
  }()

  private static func flag(
    _ agent: String = "agent-1",
    on items: [String],
  ) throws -> AgentFlag {
    try AgentFlag(
      agent: agent,
      name: "Claude Code",
      color: .purple,
      items: Set(items.map { item in
        try ItemIdentifier(validating: item)
      }),
    )
  }

  /// A motion that has gone from the old flags to the new ones and run for the seconds.
  private static func moved(
    from old: [AgentFlag],
    to new: [AgentFlag],
    after seconds: Double = 0,
    isReduced: Bool = false,
  ) -> FlagMotion {
    var motion = FlagMotion()
    motion.retarget(from: old, to: new, scene: scene, zoom: 1, isReduced: isReduced)
    motion.pass(seconds)
    return motion
  }

  private static func drawn(
    _ motion: FlagMotion,
    toward flags: [AgentFlag],
  ) -> [DrawnFlag] {
    motion.drawn(toward: flags, scene: scene, zoom: 1)
  }

  /// The flags at rest on the items.
  private static func resting(_ flags: [AgentFlag]) -> [DrawnFlag] {
    FlagMotion().drawn(toward: flags, scene: scene, zoom: 1)
  }

  /// The one line of the agent's flag bearing a tab, if exactly one does.
  private static func bearer(
    of agent: String = "agent-1",
    in flags: [DrawnFlag],
  ) -> DrawnFlag.Line? {
    let bearers = flags
      .filter { flag in
        flag.agent == agent
      }
      .flatMap(\.lines)
      .filter { line in
        (line.tab?.opacity ?? 0) > 0
      }
    return bearers.count == 1 ? bearers.first : nil
  }

  /// Where each line of the flags is drawn, how opaque, and where its tab is, if any.
  private struct Look: Equatable {
    let ring: CGRect
    let radius: Double
    let opacity: Double
    let tab: CGRect?
  }

  private static func looks(_ flags: [DrawnFlag]) -> [Look] {
    flags.flatMap(\.lines).map { line in
      Look(
        ring: line.ring.frame,
        radius: line.ring.cornerRadius,
        opacity: line.opacity,
        tab: line.tab?.frame,
      )
    }
  }

  @Test(arguments: [0.0, 0.05, 0.1, 0.15, 0.2, 0.3])
  func `a new flag fades in where it lands over 0.2 s`(seconds: Double) throws {
    let flag = try Self.flag(on: ["a"])
    let motion = Self.moved(from: [], to: [flag], after: seconds)

    let line = Self.drawn(motion, toward: [flag]).first?.lines.first
    let rest = try #require(Self.resting([flag]).first?.lines.first)

    let opacity = TimingCurve.easeOut.value(at: min(seconds / FlagMotion.appearTime, 1))
    #expect(abs((line?.opacity ?? 0) - opacity) < 1e-9)
    if let line {
      #expect(line.ring == rest.ring)
      #expect(line.tab?.frame == rest.tab?.frame)
    }
    #expect(motion.isMoving == (seconds < FlagMotion.appearTime))
  }

  @Test(arguments: [0.0, 0.1, 0.15, 0.2, 0.3])
  func `a flag glides to other items in 0.3 s, its tab riding its line`(seconds: Double) throws {
    let onA = try Self.flag(on: ["a"])
    let onB = try Self.flag(on: ["b"])
    let motion = Self.moved(from: [onA], to: [onB], after: seconds)

    let drawn = Self.drawn(motion, toward: [onB])
    let line = try #require(Self.bearer(in: drawn))
    let tab = try #require(line.tab)
    let from = try #require(Self.bearer(in: Self.resting([onA])))
    let to = try #require(Self.bearer(in: Self.resting([onB])))

    let part = TimingCurve.easeInEaseOut.value(at: seconds / FlagMotion.travelTime)
    #expect(CGRect.isClose(line.ring.frame, CGRect.lerp(from.ring.frame, to.ring.frame, part)))
    #expect(abs(tab.frame.minX - (line.ring.frame.minX - line.ring.width / 2)) < 1e-6)
    #expect(abs(tab.frame.maxY - (line.ring.frame.minY + line.ring.width / 2)) < 1e-6)
    #expect(tab.opacity == 1)
    #expect(line.opacity == 1)
    #expect(drawn.flatMap(\.lines).count(where: { $0.tab != nil }) == 1)
  }

  @Test(arguments: [0.0, 0.15, 0.3])
  func `the line morphs to a group's corners while the other lines cross-fade`(
    seconds: Double,
  ) throws {
    let before = try Self.flag(on: ["a", "c"])
    let after = try Self.flag(on: ["g", "d"])
    let motion = Self.moved(from: [before], to: [after], after: seconds)

    let drawn = Self.drawn(motion, toward: [after])
    let lines = try #require(drawn.first?.lines)
    let part = TimingCurve.easeInEaseOut.value(at: seconds / FlagMotion.travelTime)
    let from = try #require(Self.bearer(in: Self.resting([before])))
    let to = try #require(Self.bearer(in: Self.resting([after])))
    let bearer = try #require(Self.bearer(in: drawn))
    let leaving = lines.first { $0.item.rawValue == "c" }
    let arriving = lines.first { $0.item.rawValue == "d" }

    #expect(bearer.item.rawValue == "g")
    let radius = from.ring.cornerRadius + (to.ring.cornerRadius - from.ring.cornerRadius) * part
    #expect(abs(bearer.ring.cornerRadius - radius) < 1e-9)
    #expect(abs((leaving?.opacity ?? 0) - (1 - part)) < 1e-9)
    #expect(abs((arriving?.opacity ?? 0) - part) < 1e-9)
  }

  @Test(arguments: [0.0, 0.25, 0.5])
  func `a flag whose agent leaves fades out where it is over 0.5 s`(seconds: Double) throws {
    let flag = try Self.flag(on: ["a"])
    let motion = Self.moved(from: [flag], to: [], after: seconds)

    let line = Self.drawn(motion, toward: []).first?.lines.first
    let rest = try #require(Self.resting([flag]).first?.lines.first)

    let opacity = 1 - TimingCurve.easeIn.value(at: seconds / FlagMotion.leaveTime)
    #expect(abs((line?.opacity ?? 0) - opacity) < 1e-9)
    if let line {
      #expect(line.ring == rest.ring)
      #expect(line.tab?.frame == rest.tab?.frame)
    }
    #expect(motion.isMoving == (seconds < FlagMotion.leaveTime))
  }

  @Test
  func `a new target part way glides on from where the flag is drawn`() throws {
    let onA = try Self.flag(on: ["a"])
    let onB = try Self.flag(on: ["b"])
    let onD = try Self.flag(on: ["d"])
    var motion = Self.moved(from: [onA], to: [onB], after: 0.1)
    let justBefore = Self.drawn(motion, toward: [onB])

    motion.retarget(from: [onB], to: [onD], scene: Self.scene, zoom: 1, isReduced: false)
    let atRetarget = Self.drawn(motion, toward: [onD])
    motion.pass(FlagMotion.travelTime)

    #expect(Self.looks(atRetarget) == Self.looks(justBefore))
    #expect(Self.drawn(motion, toward: [onD]) == Self.resting([onD]))
    #expect(!motion.isMoving)
  }

  @Test
  func `a flag coming back as it fades out fades back in from its opacity`() throws {
    let flag = try Self.flag(on: ["a"])
    var motion = Self.moved(from: [flag], to: [], after: 0.25)
    let fading = try #require(Self.drawn(motion, toward: []).first?.lines.first)

    motion.retarget(from: [], to: [flag], scene: Self.scene, zoom: 1, isReduced: false)
    let back = try #require(Self.drawn(motion, toward: [flag]).first?.lines.first)
    motion.pass(0.1)
    let later = try #require(Self.drawn(motion, toward: [flag]).first?.lines.first)
    motion.pass(0.1)

    #expect(back == fading)
    #expect(later.opacity > fading.opacity)
    #expect(Self.drawn(motion, toward: [flag]) == Self.resting([flag]))
  }

  @Test
  func `an agent leaving part way fades out where its flag is drawn`() throws {
    let onA = try Self.flag(on: ["a"])
    let onB = try Self.flag(on: ["b"])
    var motion = Self.moved(from: [onA], to: [onB], after: 0.15)
    let justBefore = Self.drawn(motion, toward: [onB])

    motion.retarget(from: [onB], to: [], scene: Self.scene, zoom: 1, isReduced: false)
    let atLeaving = Self.drawn(motion, toward: [])
    motion.pass(0.25)
    let fading = try #require(Self.bearer(in: Self.drawn(motion, toward: [])))
    motion.pass(0.25)

    #expect(Self.looks(atLeaving) == Self.looks(justBefore))
    #expect(fading.ring == Self.bearer(in: justBefore)?.ring)
    #expect(fading.opacity < 1)
    #expect(Self.drawn(motion, toward: []).isEmpty)
    #expect(!motion.isMoving)
  }

  @Test(arguments: [0.0, 0.05, 0.1, 0.15, 0.2, 0.25, 0.3])
  func `with Reduce Motion nothing glides: the flag fades out and in over 0.3 s`(
    seconds: Double,
  ) throws {
    let onA = try Self.flag(on: ["a"])
    let onB = try Self.flag(on: ["b"])
    let motion = Self.moved(from: [onA], to: [onB], after: seconds, isReduced: true)

    let lines = Self.drawn(motion, toward: [onB]).flatMap(\.lines)
    let from = try #require(Self.resting([onA]).first?.lines.first)
    let to = try #require(Self.resting([onB]).first?.lines.first)
    let part = TimingCurve.easeInEaseOut.value(at: seconds / FlagMotion.travelTime)

    for line in lines {
      #expect(line.ring == from.ring || line.ring == to.ring)
      #expect(line.tab?.frame == from.tab?.frame || line.tab?.frame == to.tab?.frame)
    }
    let leaving = lines.first { $0.ring == from.ring }
    let arriving = lines.first { $0.ring == to.ring }
    #expect(abs((leaving?.opacity ?? 0) - (1 - part)) < 1e-9)
    #expect(abs((arriving?.opacity ?? 0) - part) < 1e-9)
  }

  @Test
  func `two agents move on their own`() throws {
    let first = try Self.flag("agent-1", on: ["a"])
    let firstOn = try Self.flag("agent-1", on: ["b"])
    let second = try Self.flag("agent-2", on: ["e"])
    let secondOn = try Self.flag("agent-2", on: ["g"])

    var both = FlagMotion()
    both.retarget(
      from: [first, second],
      to: [firstOn, secondOn],
      scene: Self.scene,
      zoom: 1,
      isReduced: false,
    )
    both.pass(0.1)
    both.retarget(
      from: [firstOn, secondOn],
      to: [firstOn, second],
      scene: Self.scene,
      zoom: 1,
      isReduced: false,
    )
    both.pass(0.1)
    let alone = Self.moved(from: [first], to: [firstOn], after: 0.2)

    let drawn = Self.drawn(both, toward: [firstOn, second])
    #expect(drawn.first { $0.agent == "agent-1" } == Self.drawn(alone, toward: [firstOn]).first)
    #expect(both.isMoving)
    both.pass(0.1)
    #expect(both.isMoving)
    both.pass(0.2)
    #expect(!both.isMoving)
  }

  @Test
  func `a flag whose items stay put does not move, nor does a new name`() throws {
    let flag = try Self.flag(on: ["a"])
    let renamed = try AgentFlag(
      agent: "agent-1",
      name: "Other",
      color: .teal,
      items: [ItemIdentifier(validating: "a")],
    )

    let motion = Self.moved(from: [flag], to: [renamed])

    #expect(!motion.isMoving)
    #expect(motion.remaining == 0)
    #expect(Self.drawn(motion, toward: [renamed]) == Self.resting([renamed]))
  }

  @Test(arguments: [0.0, 0.15, 0.3])
  func `a line passing from a box to an ellipse is drawn with both forms, together whole`(
    seconds: Double,
  ) throws {
    let onA = try Self.flag(on: ["a"])
    let onE = try Self.flag(on: ["e"])
    let motion = Self.moved(from: [onA], to: [onE], after: seconds)

    let line = try #require(Self.bearer(in: Self.drawn(motion, toward: [onE])))
    let part = TimingCurve.easeInEaseOut.value(at: seconds / FlagMotion.travelTime)

    #expect(abs((line.forms[.rectangle] ?? 0) - (1 - part)) < 1e-9)
    #expect(abs((line.forms[.ellipse] ?? 0) - part) < 1e-9)
  }

  @Test
  func `a flag on an item growing in is drawn round it at its scale`() throws {
    let flag = try Self.flag(on: ["a"])
    let look = try [ItemIdentifier(validating: "a"): ItemLook(opacity: 0.5, scale: 0.92)]

    let drawn = FlagMotion().drawn(toward: [flag], scene: Self.scene, zoom: 1, looks: look)
    let line = try #require(drawn.first?.lines.first)
    let full = try #require(Self.resting([flag]).first?.lines.first)

    #expect(abs(line.ring.frame.width - (full.ring.frame.width - 8)) < 1e-9)
    #expect(abs(line.ring.frame.midX - full.ring.frame.midX) < 1e-9)
  }
}

private extension CGRect {
  static func lerp(
    _ from: CGRect,
    _ to: CGRect,
    _ part: Double,
  ) -> CGRect {
    CGRect(
      x: from.minX + (to.minX - from.minX) * part,
      y: from.minY + (to.minY - from.minY) * part,
      width: from.width + (to.width - from.width) * part,
      height: from.height + (to.height - from.height) * part,
    )
  }

  static func isClose(
    _ one: CGRect,
    _ other: CGRect,
  ) -> Bool {
    abs(one.minX - other.minX) < 1e-6 && abs(one.minY - other.minY) < 1e-6
      && abs(one.width - other.width) < 1e-6 && abs(one.height - other.height) < 1e-6
  }
}
