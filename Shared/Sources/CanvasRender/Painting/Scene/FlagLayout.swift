import CoreBehaviour
import CoreDiagram
import CoreGraphics
import CoreText
import Foundation

/// Where agents' marks are painted on a scene at a zoom, in the scene's units: round each
/// flagged shape, note and card, the change ring's own line (`ScenePainter.ringGeometry`) in the
/// agent's colour, a second agent's on the same item just outside the first. Each flag's name tab
/// sits on the top-left of the outermost line round its topmost, then leftmost, item; tabs on
/// one item stand side by side on one baseline. A tab keeps its size on screen and stays inside
/// the canvas area.
package struct FlagLayout: Equatable, Sendable {
  /// One agent's line round one item.
  package struct Outline: Equatable, Sendable {
    /// The agent's own id.
    package let agent: String

    /// The item the line runs round.
    package let item: ItemIdentifier

    /// The agent's colour.
    package let color: AgentFlag.Color

    /// The item's form, which the line follows.
    package let form: ShapeForm

    /// Where the line runs: the change ring's geometry.
    package let ring: ScenePainter.RingGeometry
  }

  /// One flag's name tab.
  package struct Tab: Equatable, Sendable {
    /// The agent's own id.
    package let agent: String

    /// The item the tab sits on.
    package let item: ItemIdentifier

    /// The agent's colour.
    package let color: AgentFlag.Color

    /// The name to show.
    package let name: String

    /// The tab's frame.
    package let frame: CGRect
  }

  /// The tab's height, in points on screen.
  package static let tabHeight = 18.0

  /// The room either side of the tab's name, in points on screen.
  package static let tabPadding = 6.0

  /// The room between two tabs side by side, in points on screen.
  package static let tabSpacing = 4.0

  /// The size of the tab's text, in points on screen.
  package static let fontSize = 11.0

  /// The lines, in the order of the flags.
  package let outlines: [Outline]

  /// The tabs, one to each flag with an item in the scene, in the order of the flags.
  package let tabs: [Tab]

  /// The items any flag is on.
  package let flagged: Set<ItemIdentifier>

  /// The layout of the flags, in the order given, on the scene at the zoom, each item where its
  /// look, if any, draws it: at its scale about its centre. The names are measured by the width
  /// the given function gives, in points on screen.
  package init(
    flags: [AgentFlag],
    scene: DiagramScene,
    zoom: Double,
    looks: [ItemIdentifier: ItemLook] = [:],
    nameWidth: (String) -> Double = FlagLayout.nameWidth,
  ) {
    let items = Self.items(of: scene, looks: looks)
    var lanes: [ItemIdentifier: Int] = [:]
    var outlines: [Outline] = []
    var bearers: [(flag: AgentFlag, item: Item)] = []
    for flag in flags {
      let held = items.filter { item in
        flag.items.contains(item.id)
      }
      for item in held {
        let lane = lanes[item.id, default: 0]
        lanes[item.id] = lane + 1
        outlines.append(Outline(
          agent: flag.agent,
          item: item.id,
          color: flag.color,
          form: item.form,
          ring: Self.ring(round: item, lane: lane, zoom: zoom),
        ))
      }
      if let bearer = held.min(by: Self.isAbove) {
        bearers.append((flag, bearer))
      }
    }
    self.outlines = outlines
    tabs = Self.tabs(
      on: bearers,
      lanes: lanes,
      within: CanvasArea.rect(around: scene),
      zoom: zoom,
      nameWidth: nameWidth,
    )
    flagged = Set(lanes.keys)
  }

  /// One tab to each flag, on its item: every tab on one item in a row along one baseline,
  /// sitting on the outermost line round that item.
  private static func tabs(
    on bearers: [(flag: AgentFlag, item: Item)],
    lanes: [ItemIdentifier: Int],
    within area: CGRect,
    zoom: Double,
    nameWidth: (String) -> Double,
  ) -> [Tab] {
    var ends: [ItemIdentifier: Double] = [:]
    return bearers.map { flag, item in
      let outer = ring(round: item, lane: max(lanes[item.id, default: 1] - 1, 0), zoom: zoom)
      let frame = tabFrame(
        on: outer,
        nameWidth: nameWidth(flag.name),
        after: ends[item.id],
        within: area,
        zoom: zoom,
      )
      ends[item.id] = frame.maxX
      return Tab(agent: flag.agent, item: item.id, color: flag.color, name: flag.name, frame: frame)
    }
  }

  /// The change ring's line round the item, in the lane.
  private static func ring(
    round item: Item,
    lane: Int,
    zoom: Double,
  ) -> ScenePainter.RingGeometry {
    ScenePainter.ringGeometry(
      form: item.form,
      frame: item.frame,
      cornerRadius: item.cornerRadius,
      zoom: zoom,
      lane: lane,
    )
  }

  /// The change rings, less those round an item a flag is on: two marks must not double up.
  package func hidingRings(_ rings: [ItemIdentifier: Double]) -> [ItemIdentifier: Double] {
    rings.filter { item, _ in
      !flagged.contains(item)
    }
  }

  /// The change rings split by who is known to have made each change: the grey ones, of items
  /// with no owner, and one flag to each owner on its items still showing, in the order of the
  /// owners' ids. A ring played out shows in neither.
  package static func ringMarks(
    rings: [ItemIdentifier: Double],
    owners: [ItemIdentifier: ChangeOwner],
  ) -> (grey: [ItemIdentifier: Double], flags: [AgentFlag]) {
    let showing = rings.filter { _, opacity in
      opacity > 0
    }
    let grey = showing.filter { item, _ in
      owners[item] == nil
    }
    var owned: [ChangeOwner: Set<ItemIdentifier>] = [:]
    for item in showing.keys {
      if let owner = owners[item] {
        owned[owner, default: []].insert(item)
      }
    }
    let flags = owned
      .sorted { one, other in
        one.key.agent < other.key.agent
      }
      .map { owner, items in
        AgentFlag(agent: owner.agent, name: owner.name, color: owner.color, items: items)
      }
    return (grey, flags)
  }

  /// The font a tab's name is drawn in, at its size on screen.
  package static var font: CTFont {
    CTFontCreateUIFontForLanguage(.emphasizedSystem, fontSize, nil)
      ?? CTFontCreateWithName("Helvetica-Bold" as CFString, fontSize, nil)
  }

  /// The width of the name in the tab's font, in points on screen.
  package static func nameWidth(_ name: String) -> Double {
    CTLineGetTypographicBounds(line(name, color: nil), nil, nil, nil)
  }

  /// The name as one line of the tab's font, in the colour.
  static func line(
    _ name: String,
    color: CGColor?,
  ) -> CTLine {
    var attributes: [NSAttributedString.Key: Any] = [
      NSAttributedString.Key(kCTFontAttributeName as String): font,
    ]
    if let color {
      attributes[NSAttributedString.Key(kCTForegroundColorAttributeName as String)] = color
    }
    return CTLineCreateWithAttributedString(
      NSAttributedString(string: name, attributes: attributes),
    )
  }

  /// A shape, note or card a flag can be on: its id, its form, its frame and its corner radius.
  private struct Item {
    let id: ItemIdentifier
    let form: ShapeForm
    let frame: CGRect
    let cornerRadius: Double
  }

  /// The frame of a tab for a name of the width on screen, sitting on the ring's top-left, kept
  /// inside the area, and past the end of the tab before it on the same item, if any.
  private static func tabFrame(
    on ring: ScenePainter.RingGeometry,
    nameWidth: Double,
    after end: Double?,
    within area: CGRect,
    zoom: Double,
  ) -> CGRect {
    let size = CGSize(width: (nameWidth + tabPadding * 2) / zoom, height: tabHeight / zoom)
    let start = max(min(ring.frame.minX - ring.width / 2, area.maxX - size.width), area.minX)
    let origin = CGPoint(
      x: end.map { end in
        max(start, end + tabSpacing / zoom)
      } ?? start,
      y: max(ring.frame.minY + ring.width / 2 - size.height, area.minY),
    )
    return CGRect(origin: origin, size: size)
  }

  /// Every shape, note and card of the scene, in the order the scene holds them, each at the
  /// scale its look gives it.
  private static func items(
    of scene: DiagramScene,
    looks: [ItemIdentifier: ItemLook],
  ) -> [Item] {
    let items = scene.shapes.map { shape in
      Item(
        id: shape.id,
        form: shape.form,
        frame: shape.frame.cgRect,
        cornerRadius: shape.cornerRadius,
      )
    }
      + scene.notes.map { note in
        Item(
          id: note.id,
          form: .rectangle,
          frame: note.frame.cgRect,
          cornerRadius: ScenePainter.noteCornerRadius,
        )
      }
      + scene.figures.map { figure in
        Item(
          id: figure.id,
          form: .rectangle,
          frame: figure.frame.cgRect,
          cornerRadius: ScenePainter.figureCornerRadius,
        )
      }
    return items.map { item in
      guard let scale = looks[item.id]?.scale, scale != 1 else {
        return item
      }

      let frame = item.frame
      let size = CGSize(width: frame.width * scale, height: frame.height * scale)
      return Item(
        id: item.id,
        form: item.form,
        frame: CGRect(
          x: frame.midX - size.width / 2,
          y: frame.midY - size.height / 2,
          width: size.width,
          height: size.height,
        ),
        cornerRadius: item.cornerRadius * scale,
      )
    }
  }

  /// Each flag as drawn at rest, in the order of the flags: its lines, opaque, the tab on the
  /// line round the item it sits on. A flag with no item in the scene draws nothing.
  package var drawnFlags: [DrawnFlag] {
    var flags: [DrawnFlag] = []
    for outline in outlines {
      let tab = tabs.first { tab in
        tab.agent == outline.agent && tab.item == outline.item
      }
      let line = DrawnFlag.Line(
        item: outline.item,
        forms: [outline.form.outlineForm: 1],
        ring: outline.ring,
        opacity: 1,
        tab: tab.map { tab in
          DrawnFlag.Tab(name: tab.name, frame: tab.frame, opacity: 1)
        },
      )
      if let index = flags.firstIndex(where: { $0.agent == outline.agent }) {
        flags[index].lines.append(line)
      } else {
        flags.append(DrawnFlag(agent: outline.agent, color: outline.color, lines: [line]))
      }
    }
    return flags
  }

  /// Whether the item is higher than the other, or as high and further left.
  private static func isAbove(
    _ item: Item,
    _ other: Item,
  ) -> Bool {
    (item.frame.minY, item.frame.minX) < (other.frame.minY, other.frame.minX)
  }
}
