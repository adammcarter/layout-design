import CoreGeometry
import CoreLayout
import Testing

struct RoutingLabelBordersTests {
  private static let label = Size(width: 100, height: 22)

  /// How far above a group's top edge its title reaches, and how far below.
  private static let titleStrip = (above: 10.0, below: 20.0)

  private static func solid(
    _ frame: Rect,
    in container: Int? = nil,
  ) -> RoutingBox {
    RoutingBox(frame: frame, container: container)
  }

  private static func group(_ frame: Rect) -> RoutingBox {
    RoutingBox(frame: frame, isOpen: true)
  }

  private static func route(
    _ boxes: [RoutingBox],
    from: Int,
    to: Int,
  ) -> Route {
    Routing(
      of: boxes,
      joinedBy: [RoutingLink(from: from, to: to, label: label)],
    ).routes[0]
  }

  private static func labelFrame(of route: Route) -> Rect {
    Rect(
      x: route.labelPoint.x - label.width / 2,
      y: route.labelPoint.y - label.height / 2,
      width: label.width,
      height: label.height,
    )
  }

  /// Whether a label lies across one of a group's four edges, or over the strip its title
  /// sits in along the top edge.
  private static func crosses(
    _ label: Rect,
    _ group: Rect,
  ) -> Bool {
    let edges = [
      Rect(x: group.minX, y: group.minY, width: group.size.width, height: 0),
      Rect(x: group.minX, y: group.maxY, width: group.size.width, height: 0),
      Rect(x: group.minX, y: group.minY, width: 0, height: group.size.height),
      Rect(x: group.maxX, y: group.minY, width: 0, height: group.size.height),
    ]
    let strip = Rect(
      x: group.minX,
      y: group.minY - titleStrip.above,
      width: group.size.width,
      height: titleStrip.above + titleStrip.below,
    )

    return (edges + [strip]).contains { edge in
      label.intersects(edge)
    }
  }

  @Test
  func `a label whose usual spot crosses a group's top edge slides inside, off the room above`() {
    let group = Rect(x: 0, y: 200, width: 300, height: 300)
    let boxes = [
      Self.group(group),
      Self.solid(Rect(x: 100, y: 60, width: 100, height: 40)),
      Self.solid(Rect(x: 100, y: 300, width: 100, height: 40), in: 0),
    ]
    let usual = Route(from: boxes[1].frame, to: boxes[2].frame)

    let route = Self.route(boxes, from: 1, to: 2)

    #expect(Self.crosses(Self.labelFrame(of: usual), group))
    #expect(route.points == usual.points)
    #expect(!Self.crosses(Self.labelFrame(of: route), group))
    #expect(route.labelPoint.x == 150)
    #expect(route.labelPoint.y > group.minY)
  }

  @Test
  func `a label on an arrow that crosses two groups' edges keeps off both`() {
    let upper = Rect(x: 0, y: 0, width: 300, height: 200)
    let lower = Rect(x: 0, y: 260, width: 300, height: 200)
    let boxes = [
      Self.group(upper),
      Self.solid(Rect(x: 100, y: 120, width: 100, height: 40), in: 0),
      Self.group(lower),
      Self.solid(Rect(x: 100, y: 340, width: 100, height: 40), in: 2),
    ]
    let usual = Route(from: boxes[1].frame, to: boxes[3].frame)

    let route = Self.route(boxes, from: 1, to: 3)

    #expect(Self.crosses(Self.labelFrame(of: usual), lower))
    #expect(route.points == usual.points)
    #expect(!Self.crosses(Self.labelFrame(of: route), upper))
    #expect(!Self.crosses(Self.labelFrame(of: route), lower))
    #expect(route.labelPoint.x == 150)
  }

  @Test
  func `a label on an arrow inside one group stays where the rule for one route puts it`() {
    let boxes = [
      Self.group(Rect(x: 0, y: 0, width: 400, height: 400)),
      Self.solid(Rect(x: 100, y: 60, width: 100, height: 40), in: 0),
      Self.solid(Rect(x: 100, y: 300, width: 100, height: 40), in: 0),
    ]

    let route = Self.route(boxes, from: 1, to: 2)

    #expect(route == Route(from: boxes[1].frame, to: boxes[2].frame))
  }

  @Test
  func `a label with no spot clear of the edge on its arrow keeps its usual spot`() {
    let boxes = [
      Self.group(Rect(x: 0, y: 200, width: 300, height: 300)),
      Self.solid(Rect(x: 100, y: 150, width: 100, height: 40)),
      Self.solid(Rect(x: 100, y: 230, width: 100, height: 40), in: 0),
    ]

    let route = Self.route(boxes, from: 1, to: 2)

    #expect(route == Route(from: boxes[1].frame, to: boxes[2].frame))
  }
}
