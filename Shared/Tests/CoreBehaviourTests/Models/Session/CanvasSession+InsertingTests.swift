import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreLayout
import Testing

/// A shape inserted around a point: it lands with its middle there when that covers nothing,
/// else at the nearest free spot the room search finds; it gets a readable id; and nothing
/// already drawn moves.
struct CanvasSessionInsertingTests {
  /// What stands in the way of a shape inserted at a point.
  enum Blocker: CaseIterable, CustomTestStringConvertible {
    case box
    case card
    case nearBox
    case nearCard

    var testDescription: String {
      switch self {
      case .box: "a box under the point"
      case .card: "a note's card under the point"
      case .nearBox: "a box 20 from where it would land"
      case .nearCard: "a note's card 20 from where it would land"
      }
    }
  }

  /// A shape to insert, of the form and with the title, waiting for a place and an id.
  static func template(
    _ title: String,
    form: ShapeForm = .rectangle,
  ) throws -> DiagramShape {
    try Sample.shape("template", form: form, title: title)
  }

  /// The session's insertion of the shape around the point, and the diagram once it is saved.
  static func insert(
    _ shape: DiagramShape,
    around centre: Point,
    into diagram: Diagram,
  ) throws -> (insertion: Insertion, after: Diagram) {
    let insertion = try #require(
      CanvasSession().insertion(
        of: shape,
        around: centre,
        on: DragSample.scene(of: diagram),
        of: diagram,
        measurer: FixedWidthMeasurer(),
      ),
    )
    return try (insertion, diagram.applying(insertion.edits))
  }

  /// The item's frame where the diagram's scene draws it.
  static func frame(
    of item: ItemIdentifier,
    in diagram: Diagram,
  ) throws -> Rect {
    try #require(DragSample.scene(of: diagram).shapes.first { shape in
      shape.id == item
    }).frame
  }

  /// The gap between two rectangles, the wider of across and down; below 0 when they overlap.
  static func gap(
    _ first: Rect,
    _ second: Rect,
  ) -> Double {
    max(
      max(first.minX - second.maxX, second.minX - first.maxX),
      max(first.minY - second.maxY, second.minY - first.maxY),
    )
  }

  @Test(
    arguments: [
      ("Service", ShapeForm.rectangle),
      ("", .rectangle),
      ("Text", .textOnly),
      ("Decide", .diamond),
      ("Start", .ellipse),
      ("Group", .frame),
    ],
  )
  func `a shape inserted at a free point has its middle there, sized as the scene sizes it`(
    title: String,
    form: ShapeForm,
  ) throws {
    let diagram = try DragSample.placed()
    let template = try Self.template(title, form: form)
    let centre = Point(x: 700, y: 500)

    let (insertion, after) = try Self.insert(template, around: centre, into: diagram)

    let frame = try Self.frame(of: insertion.item, in: after)
    #expect(frame.center == centre)
    #expect(try frame.size == Sample.sceneShape(template).frame.size)
    var expected = template
    expected.id = insertion.item
    expected.position = DiagramPosition(point: frame.origin, isPlacedByPerson: true)
    #expect(after.shapes.last == expected)
    #expect(insertion.edits.first == .addShape(expected))
  }

  @Test
  func `each insert gets a readable id of its own: service, service-2, service-3, and shape`(
  ) throws {
    var diagram = try DragSample.placed()
    var identifiers: [String] = []
    for title in ["Service", "Service", "Service", ""] {
      let (insertion, after) = try Self.insert(
        Self.template(title),
        around: Point(x: 700, y: 500),
        into: diagram,
      )
      identifiers.append(insertion.item.rawValue)
      diagram = after
    }

    #expect(identifiers == ["service", "service-2", "service-3", "shape"])
  }

  @Test(arguments: Blocker.allCases)
  func `at a point that is covered or too near, it lands at the room search's nearest free spot`(
    blocker: Blocker,
  ) throws {
    let diagram = try DragSample.noted(placed: true)
    let scene = DragSample.scene(of: diagram)
    let template = try Self.template("Service")
    let size = try Sample.sceneShape(template).frame.size
    let card = try DragSample.card(of: "note-3", in: scene)
    let boxC = try DragSample.frame(of: "c", in: scene)
    let centre = switch blocker {
    case .box: try DragSample.middle(of: "b", in: scene)
    case .card: card.center
    case .nearBox: Point(x: boxC.maxX + 20 + size.width / 2, y: boxC.center.y)
    case .nearCard: Point(x: card.maxX + 20 + size.width / 2, y: card.center.y)
    }

    let (insertion, after) = try Self.insert(template, around: centre, into: diagram)

    let frame = try Self.frame(of: insertion.item, in: after)
    #expect(frame.center != centre)
    let walls = scene.shapes.map(\.frame) + scene.notes.map(\.frame)
      + scene.connectors.compactMap(\.label?.frame)
    for wall in walls {
      #expect(Self.gap(frame, wall) >= 40 - 0.5, "\(frame) is near \(wall)")
    }
    let liked = Point(x: centre.x - size.width / 2, y: centre.y - size.height / 2)
    let request = RoomRequest(
      size: size,
      anchor: Rect(x: liked.x - 40, y: centre.y, width: 0, height: 0),
      stack: 0,
      preference: RoomPreference(origin: liked, clearance: 40),
    )
    let search = RoomSearch(
      walls: walls,
      lines: scene.connectors.map(\.points)
        + scene.notes.compactMap(\.pin).map { pin in [pin.start, pin.end] },
    )
    #expect(search.origins(for: [request]) == [frame.origin])
  }

  @Test(arguments: [FlowDirection.down, .right])
  func `on a diagram never dragged an insert moves nothing and pins every shape and note`(
    direction: FlowDirection,
  ) throws {
    let diagram = try DragSample.arranged(direction)
    let before = DragSample.scene(of: diagram)

    let (insertion, after) = try Self.insert(
      Self.template("Service"),
      around: Point(x: 3000, y: 3000),
      into: diagram,
    )

    let scene = DragSample.scene(of: after)
    for shape in before.shapes {
      #expect(try DragSample.frame(of: shape.id.rawValue, in: scene) == shape.frame)
    }
    for note in before.notes {
      #expect(try DragSample.card(of: note.id.rawValue, in: scene) == note.frame)
    }
    let wrapping = ["outer", "inner"]
    let pinned = after.shapes.filter { shape in
      !wrapping.contains(shape.id.rawValue)
    }
    #expect(pinned.allSatisfy { $0.position != nil })
    #expect(after.notes.allSatisfy { $0.position != nil })
    for edit in insertion.edits.dropFirst() {
      guard case let .move(_, to: position) = edit else {
        Issue.record("\(edit) is not a pin")
        continue
      }

      #expect(position?.isPlacedByPerson == false)
    }
    #expect(insertion.edits.count == 1 + (pinned.count - 1) + after.notes.count)
  }

  @Test
  func `nothing is inserted while a gesture is under way`() throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    try session.doubleClick("a", of: diagram)
    try #require(session.isEditingText)

    let insertion = try session.insertion(
      of: Self.template("Service"),
      around: Point(x: 700, y: 500),
      on: scene,
      of: diagram,
      measurer: FixedWidthMeasurer(),
    )

    #expect(insertion == nil)
  }
}
