import CoreBehaviour
import CoreDiagram
import CoreGeometry

/// Large diagrams of boxes in groups, joined by a tree of arrows in each group, a chain
/// between the groups and some links across them, with every box placed where the first
/// layout puts it; and a seeded series of the moves and edits a person or an agent makes.
enum LargeSample {
  /// Which boxes have arrows.
  enum Kind: CaseIterable {
    /// Every box.
    case linked

    /// All but three boxes in ten.
    case loose
  }

  private static let groupNames = [
    "Edge", "Identity", "Orders", "Catalog", "Payments", "Data", "Ops", "Analytics",
  ]
  private static let words = [
    "gateway", "service", "worker", "store", "cache", "queue", "index", "auth", "ledger", "sync",
  ]

  /// The diagram of that many boxes with every box placed where the first layout puts it.
  static func placed(
    count: Int,
    kind: Kind,
    measurer: some TextMeasuring,
  ) throws -> Diagram {
    let diagram = try diagram(count: count, kind: kind)
    let scene = DiagramScene(diagram: diagram, measurer: measurer)
    let edits: [DiagramEdit] = scene.shapes.filter { $0.form != .frame }.map { shape in
      .move(shape.id, to: DiagramPosition(point: shape.frame.origin, isPlacedByPerson: true))
    }

    return try diagram.applying(edits)
  }

  /// The edits of one step of a seeded series: a box moved, two boxes moved, a box renamed
  /// with a longer title, an arrow added with a label, then a box taken away, and round again.
  static func edits(
    step: Int,
    on diagram: Diagram,
    random: inout SeededRandom,
  ) throws -> [DiagramEdit] {
    let boxes = diagram.shapes.filter { $0.form != .frame }
    let pick = { (random: inout SeededRandom) in boxes[random.next(below: boxes.count)] }
    switch step % 5 {
    case 0:
      return [moved(pick(&random), random: &random)]
    case 1:
      return [moved(pick(&random), random: &random), moved(pick(&random), random: &random)]
    case 2:
      var shape = pick(&random)
      shape.title = "Orders reconciliation and settlement svc"
      return [.changeShape(shape)]
    case 3:
      let from = pick(&random)
      let to = pick(&random)
      return try [.addConnector(arrow(
        id: "added\(step)",
        from: from.id.rawValue,
        to: to.id.rawValue,
        label: "publishes",
      ))]
    default:
      return [.remove(pick(&random).id)]
    }
  }

  private static func moved(
    _ shape: DiagramShape,
    random: inout SeededRandom,
  ) -> DiagramEdit {
    let origin = shape.position?.point ?? .zero
    let point = Point(
      x: origin.x + Double(random.next(below: 601) - 300),
      y: origin.y + Double(random.next(below: 601) - 300),
    )

    return .move(shape.id, to: DiagramPosition(point: point, isPlacedByPerson: true))
  }

  /// An arrow between two boxes, named by their places.
  private struct Pair {
    let from: Int
    let to: Int
    let label: String
  }

  private static func diagram(
    count: Int,
    kind: Kind,
  ) throws -> Diagram {
    let groups = groupCount(count)
    let frames = try (0 ..< groups).map { group in
      try shape("g\(group)", title: groupNames[group], form: .frame, container: nil)
    }
    let boxes = try (0 ..< count).map { index in
      let group = group(of: index, count: count)
      return try shape(
        "box\(index)",
        title: "\(groupNames[group]) \(words[index % words.count]) \(index)",
        form: .rectangle,
        container: "g\(group)",
      )
    }
    let arrows = try pairs(count: count, kind: kind).map { pair in
      try arrow(
        id: "box\(pair.from)--box\(pair.to)",
        from: "box\(pair.from)",
        to: "box\(pair.to)",
        label: pair.label,
      )
    }

    return try Diagram(
      title: "Large \(count)",
      direction: .down,
      shapes: frames + boxes,
      connectors: arrows,
      notes: [],
    )
  }

  /// A tree of arrows in each group, a chain between the groups and some links across them;
  /// at most one arrow between two boxes.
  private static func pairs(
    count: Int,
    kind: Kind,
  ) -> [Pair] {
    var members: [[Int]] = Array(repeating: [], count: groupCount(count))
    for index in 0 ..< count {
      members[group(of: index, count: count)].append(index)
    }

    var pairs: [Pair] = []
    var seen = Set<[Int]>()
    func add(
      _ from: Int,
      _ to: Int,
      _ label: String,
    ) {
      guard from != to, seen.insert([min(from, to), max(from, to)]).inserted else {
        return
      }

      pairs.append(Pair(from: from, to: to, label: label))
    }

    for list in members {
      for (place, box) in list.enumerated() where place > 0 {
        add(list[(place - 1) / 2], box, place % 3 == 0 ? "reads" : "")
      }
    }
    for group in 1 ..< members.count {
      add(members[group - 1][0], members[group][0], "calls")
    }
    for index in 0 ..< count where index % 7 == 3 {
      let other = (index * 13 + 5) % count
      if group(of: other, count: count) != group(of: index, count: count) {
        add(index, other, "events")
      }
    }
    guard kind == .loose else {
      return pairs
    }

    return pairs.filter { pair in
      ![1, 4, 7].contains(pair.from % 10) && ![1, 4, 7].contains(pair.to % 10)
    }
  }

  private static func groupCount(_ count: Int) -> Int {
    count <= 60 ? 6 : (count <= 100 ? 7 : 8)
  }

  private static func group(
    of index: Int,
    count: Int,
  ) -> Int {
    index * groupCount(count) / count
  }

  private static func shape(
    _ id: String,
    title: String,
    form: ShapeForm,
    container: String?,
  ) throws -> DiagramShape {
    try DiagramShape(
      id: ItemIdentifier(validating: id),
      form: form,
      title: title,
      subtitle: "",
      detail: "",
      icon: nil,
      fill: nil,
      outline: DiagramStroke(color: nil, width: 1, pattern: .solid),
      cornerRadius: 12,
      badge: nil,
      isCrossedOut: false,
      container: container.map(ItemIdentifier.init(validating:)),
      position: nil,
      size: nil,
      presetName: nil,
    )
  }

  private static func arrow(
    id: String,
    from: String,
    to: String,
    label: String,
  ) throws -> DiagramConnector {
    try DiagramConnector(
      id: ItemIdentifier(validating: id),
      from: ItemIdentifier(validating: from),
      to: ItemIdentifier(validating: to),
      label: label,
      subtitle: "",
      line: DiagramStroke(color: nil, width: 1, pattern: .solid),
      startHead: nil,
      endHead: .filled,
      badge: nil,
      isCrossedOut: false,
      presetName: nil,
    )
  }
}

/// Numbers that are the same on every run for the same seed (SplitMix64).
struct SeededRandom {
  private var state: UInt64

  init(seed: UInt64) {
    state = seed
  }

  /// A number from zero up to, but not including, the bound.
  mutating func next(below bound: Int) -> Int {
    state &+= 0x9E37_79B9_7F4A_7C15
    var mixed = state
    mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
    mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
    mixed ^= mixed >> 31
    return Int(mixed % UInt64(bound))
  }
}

/// A number that stands for everything a scene draws where it draws it: every shape's frame,
/// every arrow's points, label spot and label frame, and every note's frame (FNV-1a over the
/// numbers' bits, so it is the same on every run).
struct SceneFingerprint {
  private(set) var value: UInt64 = 0xCBF2_9CE4_8422_2325

  init(_ scene: DiagramScene) {
    for shape in scene.shapes {
      add(shape.frame)
    }
    for connector in scene.connectors {
      for point in connector.points {
        add(point)
      }
      add(connector.labelPoint)
      if let label = connector.label {
        add(label.frame)
      }
    }
    for note in scene.notes {
      add(note.frame)
    }
  }

  private mutating func add(_ rect: Rect) {
    add(rect.origin)
    add(rect.size.width)
    add(rect.size.height)
  }

  private mutating func add(_ point: Point) {
    add(point.x)
    add(point.y)
  }

  private mutating func add(_ number: Double) {
    var bits = number.bitPattern
    for _ in 0 ..< 8 {
      value = (value ^ (bits & 0xFF)) &* 0x0000_0100_0000_01B3
      bits >>= 8
    }
  }
}
