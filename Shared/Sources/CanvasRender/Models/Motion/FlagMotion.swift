import CoreBehaviour
import CoreDiagram
import CoreGraphics

/// How agents' flags move, as a collaborator's pointer does: a flag that appears fades in where
/// it lands over 0.2 s; one whose agent turns to other items glides there over 0.3 s, eased in
/// and out, its tab and the line it rides moving as one while its other lines fade out and the
/// new ones fade in; one whose agent goes idle or leaves fades out where it is over 0.5 s. A new
/// target part way starts again from where the flag is drawn, so nothing jumps. With Reduce
/// Motion nothing glides: the flag fades out where it was and in where it goes over 0.3 s.
///
/// Pure sums with no clock: it is moved on by the seconds that pass (`pass`), and where each
/// flag is going is read afresh from the scene at each drawing, so a flag follows its items.
public struct FlagMotion: Equatable, Sendable {
  /// How long a flag takes to fade in.
  public static let appearTime = 0.2

  /// How long a flag takes to glide to other items.
  public static let travelTime = 0.3

  /// How long a flag takes to fade out.
  public static let leaveTime = 0.5

  /// One flag's move: from where it was drawn as it began, if anywhere, toward wherever its
  /// agent's items lie at each moment, over its duration, eased by its curve.
  /// How long one part of a run takes, and how it eases.
  fileprivate struct Timing: Equatable, Sendable {
    var duration: Double
    var curve: TimingCurve

    /// How far along this part is at the seconds, from 0 to 1.
    func part(at elapsed: Double) -> Double {
      curve.value(at: duration > 0 ? elapsed / duration : 1)
    }
  }

  fileprivate struct Run: Equatable, Sendable {
    var from: DrawnFlag?
    var elapsed = 0.0

    /// How a line moving on from one drawn before moves, its tab with it.
    var glide: Timing

    /// How a line with nowhere to go fades out.
    var fadeOut: Timing

    /// How a line with nothing before it fades in.
    var fadeIn: Timing

    /// Whether the tab, and the line it rides, glide from one item to another; else each line
    /// leaves or arrives where it is, as with Reduce Motion.
    var glides: Bool

    /// Whether lines pair by their items before the tab's lines pair, as when the scene changes
    /// under a flag: a line round an item that stays holds still, and the tab alone glides.
    var pairsItemsFirst = false

    /// How long the whole run takes.
    var duration: Double {
      max(glide.duration, fadeOut.duration, fadeIn.duration)
    }

    /// A run whose every part takes the duration, eased by the curve.
    init(
      from: DrawnFlag?,
      duration: Double,
      curve: TimingCurve,
      glides: Bool,
    ) {
      self.from = from
      glide = Timing(duration: duration, curve: curve)
      fadeOut = glide
      fadeIn = glide
      self.glides = glides
    }
  }

  /// Each moving flag's run, by its agent's id.
  private var runs: [String: Run] = [:]

  /// A flag at rest: nothing moves.
  public init() {}

  /// Whether any flag is moving or fading.
  public var isMoving: Bool {
    !runs.isEmpty
  }

  /// The longest time any flag has left to move, in seconds.
  public var remaining: Double {
    runs.values.map { run in
      run.duration - run.elapsed
    }
    .max() ?? 0
  }

  /// Moves every flag on by the seconds; a flag that has arrived comes to rest.
  public mutating func pass(_ seconds: Double) {
    for agent in runs.keys {
      runs[agent]?.elapsed += seconds
    }
    runs = runs.filter { _, run in
      run.elapsed < run.duration
    }
  }

  /// Brings every flag to rest where it is going.
  public mutating func settle() {
    runs = [:]
  }

  /// The flags have changed from the old to the new ones: each whose lines would lie elsewhere
  /// starts moving from where it is drawn now; the others carry on.
  public mutating func retarget(
    from old: [AgentFlag],
    to new: [AgentFlag],
    scene: DiagramScene,
    zoom: Double,
    looks: [ItemIdentifier: ItemLook] = [:],
    isReduced: Bool,
  ) {
    retarget(
      from: FlagLayout(flags: old, scene: scene, zoom: zoom, looks: looks).drawnFlags,
      to: FlagLayout(flags: new, scene: scene, zoom: zoom, looks: looks).drawnFlags,
      isReduced: isReduced,
    )
  }

  /// The scene has changed under the flags: each flag that gains or loses an item there moves
  /// from where it is drawn, its lost lines fading out where they were, its new ones fading in.
  public mutating func retarget(
    flags: [AgentFlag],
    from old: DiagramScene,
    to new: DiagramScene,
    zoom: Double,
    looks: [ItemIdentifier: ItemLook] = [:],
    isReduced: Bool,
  ) {
    retarget(
      from: FlagLayout(flags: flags, scene: old, zoom: zoom, looks: looks).drawnFlags,
      to: FlagLayout(flags: flags, scene: new, zoom: zoom, looks: looks).drawnFlags,
      isReduced: isReduced,
      isSceneChange: true,
    )
  }

  /// Each flag as drawn now, on its way to the flags given as they lie on the scene.
  package func drawn(
    toward flags: [AgentFlag],
    scene: DiagramScene,
    zoom: Double,
    looks: [ItemIdentifier: ItemLook] = [:],
  ) -> [DrawnFlag] {
    drawn(toward: FlagLayout(flags: flags, scene: scene, zoom: zoom, looks: looks).drawnFlags)
  }

  /// The rectangles every flag covers as drawn now, in the scene's units.
  public func drawnAreas(
    toward flags: [AgentFlag],
    scene: DiagramScene,
    zoom: Double,
    looks: [ItemIdentifier: ItemLook] = [:],
  ) -> [CGRect] {
    drawn(toward: flags, scene: scene, zoom: zoom, looks: looks).flatMap(\.areas)
  }

  /// Each flag as drawn now, on its way to the targets, in the order they are painted: first
  /// those leaving, with nowhere left to go, beneath the rest; among each, those with targets in
  /// their order, then those gone, in the order of their agents' ids.
  package func drawn(toward targets: [DrawnFlag]) -> [DrawnFlag] {
    let staying = Set(
      targets
        .filter { target in
          !target.lines.isEmpty
        }
        .map(\.agent),
    )
    let flags = drawnInOrder(toward: targets)
    let leaving = flags.filter { flag in
      !staying.contains(flag.agent)
    }
    return leaving + flags.filter { flag in
      staying.contains(flag.agent)
    }
  }

  /// Each flag as drawn now: those with targets in their order, then those gone.
  private func drawnInOrder(toward targets: [DrawnFlag]) -> [DrawnFlag] {
    let agents = Set(targets.map(\.agent))
    let shown = targets.map { target in
      runs[target.agent]?.drawn(toward: target) ?? target
    }
    let leaving = runs
      .filter { agent, _ in
        !agents.contains(agent)
      }
      .sorted { one, other in
        one.key < other.key
      }
      .compactMap { _, run in
        run.from.map { from in
          run.drawn(toward: DrawnFlag(agent: from.agent, color: from.color, lines: []))
        }
      }
    return (shown + leaving).filter { flag in
      !flag.lines.isEmpty
    }
  }

  /// Starts a run for each flag whose lines lie elsewhere among the new targets than among the
  /// old, from where it is drawn now.
  /// A change of scene starts a run only for a flag that gains or loses an item there; its lost
  /// lines fade out over 0.5 s, its new ones in over 0.2 s, and its tab glides over 0.3 s.
  package mutating func retarget(
    from old: [DrawnFlag],
    to new: [DrawnFlag],
    isReduced: Bool,
    isSceneChange: Bool = false,
  ) {
    let now = drawn(toward: old)
    let olds = Self.byAgent(old)
    let news = Self.byAgent(new)
    let agents = Set(olds.keys).union(news.keys)
    for agent in agents {
      let moved = isSceneChange
        ? olds[agent].map(Self.items(of:)) != news[agent].map(Self.items(of:))
        : olds[agent]?.placement != news[agent]?.placement
      guard moved else {
        continue
      }

      let from = now.first { $0.agent == agent }
      runs[agent] = Self.run(
        from: from,
        to: news[agent],
        isReduced: isReduced,
        isSceneChange: isSceneChange,
      )
    }
  }

  /// The items the flag's lines run round.
  private static func items(of flag: DrawnFlag) -> Set<ItemIdentifier> {
    Set(flag.lines.map(\.item))
  }

  /// The flags by their agents' ids, the first of any agent given twice.
  private static func byAgent(_ flags: [DrawnFlag]) -> [String: DrawnFlag] {
    var byAgent: [String: DrawnFlag] = [:]
    for flag in flags where byAgent[flag.agent] == nil {
      byAgent[flag.agent] = flag
    }
    return byAgent
  }

  /// The run from where a flag is drawn, if anywhere, to the target, if any: a fade out over
  /// 0.5 s with no target, a fade in over 0.2 s from nowhere or on the same items, a change of
  /// scene's mix of the three, else a glide over 0.3 s, a cross-fade with Reduce Motion. None
  /// when nothing is drawn nor to be.
  private static func run(
    from: DrawnFlag?,
    to target: DrawnFlag?,
    isReduced: Bool,
    isSceneChange: Bool,
  ) -> Run? {
    let from = from.flatMap { from in
      from.lines.isEmpty ? nil : from
    }
    guard let target, !target.lines.isEmpty else {
      return from.map { from in
        Run(from: from, duration: leaveTime, curve: .easeIn, glides: false)
      }
    }
    guard let from else {
      return Run(from: nil, duration: appearTime, curve: .easeOut, glides: false)
    }

    if isSceneChange {
      var run = Run(from: from, duration: travelTime, curve: .easeInEaseOut, glides: !isReduced)
      run.fadeOut = Timing(duration: leaveTime, curve: .easeIn)
      run.fadeIn = Timing(duration: appearTime, curve: .easeOut)
      run.pairsItemsFirst = true
      return run
    }
    if items(of: from) == items(of: target) {
      return Run(from: from, duration: appearTime, curve: .easeOut, glides: !isReduced)
    }
    return Run(from: from, duration: travelTime, curve: .easeInEaseOut, glides: !isReduced)
  }
}

private extension FlagMotion.Run {
  /// The flag as drawn this far along, on its way to the target. Paired lines move and change
  /// form as one; a line with no pair fades out where it was or in where it goes. When the tab's
  /// line is not paired with the line that bore it, the tab glides on its own.
  func drawn(toward target: DrawnFlag) -> DrawnFlag {
    let moved = glide.part(at: elapsed)
    var from = from?.lines ?? []
    let pairs = pairs(from: from, to: target.lines)
    let carrier = target.lines.firstIndex { $0.tab != nil }
    var carried: DrawnFlag.Tab?
    if glides, let carrier, let bearer = Self.bearer(of: from), pairs[carrier] != bearer {
      carried = from[bearer].tab
      from[bearer].tab = nil
    }
    let taken = Set(pairs.values)
    let leaving = from.indices
      .filter { index in
        !taken.contains(index)
      }
      .map { index in
        from[index].fading(by: 1 - fadeOut.part(at: elapsed))
      }
    var arriving = target.lines.indices.map { index in
      pairs[index].map { pair in
        from[pair].mixed(with: target.lines[index], moved)
      } ?? target.lines[index].fading(by: fadeIn.part(at: elapsed))
    }
    if let carrier, let carried, let to = target.lines[carrier].tab {
      arriving[carrier].tab = DrawnFlag.Tab(
        name: to.name,
        frame: DrawnFlag.Line.between(carried.frame, to.frame, moved),
        opacity: DrawnFlag.Line.between(carried.opacity, to.opacity, moved),
      )
    }
    return DrawnFlag(
      agent: target.agent,
      color: target.color,
      lines: (leaving + arriving).filter { line in
        line.opacity > 0 || (line.tab?.opacity ?? 0) > 0
      },
    )
  }

  /// The most opaque line bearing a tab, if any.
  private static func bearer(of lines: [DrawnFlag.Line]) -> Int? {
    lines.indices
      .filter { index in
        lines[index].tab != nil
      }
      .max { one, other in
        lines[one].opacity < lines[other].opacity
      }
  }

  /// The line drawn before that each line of the target moves on from, by the target line's
  /// place: the tab's line to the most opaque line bearing a tab, when the flag glides, and each
  /// other to a line round the same item; lines round the same item first when the run says so.
  private func pairs(
    from: [DrawnFlag.Line],
    to target: [DrawnFlag.Line],
  ) -> [Int: Int] {
    var pairs: [Int: Int] = [:]
    if pairsItemsFirst {
      pairByItem(&pairs, from: from, to: target)
    }
    if glides,
       let bearer = Self.bearer(of: from),
       let carrier = target.firstIndex(where: { $0.tab != nil }),
       pairs[carrier] == nil,
       !pairs.values.contains(bearer)
    {
      pairs[carrier] = bearer
    }
    pairByItem(&pairs, from: from, to: target)
    return pairs
  }

  /// Pairs each target line not yet paired with a line round the same item not yet taken.
  private func pairByItem(
    _ pairs: inout [Int: Int],
    from: [DrawnFlag.Line],
    to target: [DrawnFlag.Line],
  ) {
    for index in target.indices where pairs[index] == nil {
      let taken = Set(pairs.values)
      pairs[index] = from.indices.first { candidate in
        !taken.contains(candidate) && from[candidate].item == target[index].item
      }
    }
  }
}

private extension DrawnFlag.Line {
  /// The line, and its tab, at the share of their opacity.
  func fading(by share: Double) -> DrawnFlag.Line {
    var line = self
    line.opacity *= share
    line.tab?.opacity *= share
    return line
  }

  /// The line this far on its way to the other: where it runs, its forms, its opacity and its
  /// tab's frame all between the two; a tab only one of them bears fades out or in.
  func mixed(
    with other: DrawnFlag.Line,
    _ part: Double,
  ) -> DrawnFlag.Line {
    var forms: [ShapeForm: Double] = [:]
    for form in Set(self.forms.keys).union(other.forms.keys) {
      let weight = Self.between(self.forms[form] ?? 0, other.forms[form] ?? 0, part)
      if weight > 0 {
        forms[form] = weight
      }
    }
    let tab: DrawnFlag.Tab? = switch (self.tab, other.tab) {
    case let (.some(from), .some(to)):
      DrawnFlag.Tab(
        name: to.name,
        frame: Self.between(from.frame, to.frame, part),
        opacity: Self.between(from.opacity, to.opacity, part),
      )
    case let (.some(from), nil):
      DrawnFlag.Tab(name: from.name, frame: from.frame, opacity: from.opacity * (1 - part))
    case let (nil, .some(to)):
      DrawnFlag.Tab(name: to.name, frame: to.frame, opacity: to.opacity * part)
    case (nil, nil):
      nil
    }
    return DrawnFlag.Line(
      item: other.item,
      forms: forms,
      ring: ScenePainter.RingGeometry(
        frame: Self.between(ring.frame, other.ring.frame, part),
        cornerRadius: Self.between(ring.cornerRadius, other.ring.cornerRadius, part),
        width: Self.between(ring.width, other.ring.width, part),
      ),
      opacity: Self.between(opacity, other.opacity, part),
      tab: tab,
    )
  }

  static func between(
    _ from: Double,
    _ to: Double,
    _ part: Double,
  ) -> Double {
    from + (to - from) * part
  }

  static func between(
    _ from: CGRect,
    _ to: CGRect,
    _ part: Double,
  ) -> CGRect {
    CGRect(
      x: between(from.minX, to.minX, part),
      y: between(from.minY, to.minY, part),
      width: between(from.width, to.width, part),
      height: between(from.height, to.height, part),
    )
  }
}
