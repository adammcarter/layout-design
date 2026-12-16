import CoreGeometry
import CoreLayout

extension NoteScene {
  /// A group's title: 120 by 24 at the frame's top left, 12 in and 8 down, cut to the frame.
  static func title(of frame: Rect) -> Rect {
    let left = frame.minX + 12
    let top = frame.minY + 8

    return Rect(
      x: left,
      y: top,
      width: max(min(120, frame.maxX - left), 0),
      height: max(min(24, frame.maxY - top), 0),
    )
  }

  /// The scene of a plain sample's boxes on the given frames, its links routed as the routing
  /// under test routes them; none when a note names an item the sample does not have.
  init?(
    sample: LayoutSample,
    pins: [NotePin],
    frames: [Rect],
  ) {
    let routes = Routing(
      of: frames.map { frame in
        RoutingBox(frame: frame)
      },
      joinedBy: sample.links.map { link in
        RoutingLink(from: link.from, to: link.to, label: link.label)
      },
    ).routes

    self.init(
      frames: frames,
      isGroup: frames.map { _ in false },
      links: sample.links,
      routes: routes,
      pins: pins,
    )
  }

  /// The scene of a grouped sample's boxes and groups on the given frames, its links routed
  /// as the grouped samples route them; none when a note names an item the sample lacks.
  init?(
    sample: GroupedSample,
    pins: [NotePin],
    frames: [Rect],
  ) {
    self.init(
      frames: frames,
      isGroup: GroupTree.isGroup(holders: GroupTree.holders(of: sample.containers)),
      links: sample.links,
      routes: sample.routes(between: frames),
      pins: pins,
    )
  }

  /// The scene of boxes and groups with their links' routes, in the links' order.
  init?(
    frames: [Rect],
    isGroup: [Bool],
    links: [SampleLink],
    routes: [Route],
    pins: [NotePin],
  ) {
    let labels = zip(links, routes).map { link, route in
      RouteScore.label(of: link, on: route)
    }
    var anchors: [NoteAnchor] = []
    for pin in pins {
      guard let frame = Self.frame(of: pin.item, frames: frames, labels: labels, routes: routes)
      else {
        return nil
      }

      anchors.append(NoteAnchor(item: pin.item, frame: frame, size: pin.size))
    }

    let boxes = frames.indices.filter { !isGroup[$0] }.map { frames[$0] }
    let groups = frames.indices.filter { isGroup[$0] }.map { frames[$0] }
    self.init(
      walls: boxes + labels.compactMap(\.self) + groups.map(Self.title(of:)),
      lines: routes.map(\.points),
      borders: groups,
      notes: anchors,
    )
  }

  /// The rectangle of a note's item: a box's or group's frame, a link's label, or a rectangle
  /// of no size on the spot a link without a label would put one.
  private static func frame(
    of item: NoteItem,
    frames: [Rect],
    labels: [Rect?],
    routes: [Route],
  ) -> Rect? {
    switch item {
    case let .box(place):
      return frames.indices.contains(place) ? frames[place] : nil
    case let .link(place):
      guard labels.indices.contains(place) else {
        return nil
      }

      return labels[place] ?? Rect(origin: routes[place].labelPoint, size: .zero)
    }
  }
}
