import CoreDiagram
import CoreGeometry
import Testing

struct DiagramValidatorNumbersTests {
  static let colorFields: [NumberField] = [
    .fill,
    .outlineColor,
    .badgeColor,
    .lineColor,
  ]

  static let lengthFields: [NumberField] = [
    .outlineWidth,
    .lineWidth,
    .cornerRadius,
  ]

  static let notFinite: [Double] = [
    .nan,
    .infinity,
    -.infinity,
  ]

  @Test(
    arguments: colorFields,
    [0, 0.5, 1],
  )
  func `a colour component from 0 to 1 is accepted`(
    field: NumberField,
    value: Double,
  ) throws {
    _ = try Self.diagram(setting: field, to: value)
  }

  @Test(
    arguments: colorFields,
    [-0.001, 1.001] + notFinite,
  )
  func `a colour component outside 0 to 1 is refused`(
    field: NumberField,
    value: Double,
  ) throws {
    try Self.expectRefusal(of: field, at: value)
  }

  @Test(
    arguments: 0 ..< 4,
    [-0.001, 1.001],
  )
  func `every component of a colour is checked`(
    component: Int,
    value: Double,
  ) throws {
    var shape = try Sample.shape("a")
    shape.fill = Self.color(component: component, value: value)

    #expect(throws: DiagramError.numberOutOfRange(item: shape.id, field: .fill)) {
      try Sample.diagram(shapes: [shape])
    }
  }

  @Test(
    arguments: lengthFields,
    [0, 1, 1_000_000],
  )
  func `a width or radius of zero or more is accepted`(
    field: NumberField,
    value: Double,
  ) throws {
    _ = try Self.diagram(setting: field, to: value)
  }

  @Test(
    arguments: lengthFields,
    [-0.001] + notFinite,
  )
  func `a negative or unbounded width or radius is refused`(
    field: NumberField,
    value: Double,
  ) throws {
    try Self.expectRefusal(of: field, at: value)
  }

  @Test(arguments: [-1_000_000, 0, 1_000_000])
  func `any finite position is accepted on either axis`(value: Double) throws {
    _ = try Self.diagram(setting: .position, to: value)
    _ = try Self.diagram(withShapeAt: Point(x: 0, y: value))
    _ = try Self.diagram(withNoteAt: Point(x: value, y: value))
  }

  @Test(arguments: notFinite)
  func `a position that is not finite is refused on either axis`(value: Double) throws {
    try Self.expectRefusal(of: .position, at: value)

    #expect(throws: try DiagramError.numberOutOfRange(
      item: Sample.identifier("a"),
      field: .position,
    )) {
      try Self.diagram(withShapeAt: Point(x: 0, y: value))
    }
    #expect(throws: try DiagramError.numberOutOfRange(
      item: Sample.identifier("n"),
      field: .position,
    )) {
      try Self.diagram(withNoteAt: Point(x: 0, y: value))
    }
  }

  @Test(arguments: [40.0, 41, 2000])
  func `a side from 40 to 2000 is accepted`(value: Double) throws {
    _ = try Self.diagram(setting: .size, to: value)
    _ = try Self.diagram(withShapeSized: Size(width: 100, height: value))
  }

  @Test(arguments: [0, 39.999, 2000.001] + notFinite)
  func `a side outside 40 to 2000 is refused`(value: Double) throws {
    try Self.expectRefusal(of: .size, at: value)

    #expect(throws: try DiagramError.numberOutOfRange(item: Sample.identifier("a"), field: .size)) {
      try Self.diagram(withShapeSized: Size(width: 100, height: value))
    }
  }

  private static func expectRefusal(
    of field: NumberField,
    at value: Double,
  ) throws {
    let item = try Sample.identifier(field == .lineColor || field == .lineWidth ? "c" : "a")

    #expect(throws: DiagramError.numberOutOfRange(item: item, field: field)) {
      try diagram(setting: field, to: value)
    }
  }

  /// A diagram of one shape and one connector, with the given field set to the value.
  private static func diagram(
    setting field: NumberField,
    to value: Double,
  ) throws(DiagramError) -> Diagram {
    var shape = try Sample.shape("a")
    var connector = try Sample.connector("c", from: "a", to: "a")

    switch field {
    case .fill:
      shape.fill?.red = value
    case .outlineColor:
      shape.outline.color?.green = value
    case .outlineWidth:
      shape.outline.width = value
    case .cornerRadius:
      shape.cornerRadius = value
    case .badgeColor:
      shape.badge = DiagramBadge(text: "New", color: color(component: 3, value: value))
    case .lineColor:
      connector.line.color?.blue = value
    case .lineWidth:
      connector.line.width = value
    case .position:
      shape.position = DiagramPosition(point: Point(x: value, y: 0), isPlacedByPerson: true)
    case .size:
      shape.size = Size(width: value, height: 100)
    }

    return try Sample.diagram(shapes: [shape], connectors: [connector])
  }

  private static func diagram(withShapeAt point: Point) throws(DiagramError) -> Diagram {
    var shape = try Sample.shape("a")
    shape.position = DiagramPosition(point: point, isPlacedByPerson: false)

    return try Sample.diagram(shapes: [shape])
  }

  private static func diagram(withNoteAt point: Point) throws(DiagramError) -> Diagram {
    var note = try Sample.note("n")
    note.position = DiagramPosition(point: point, isPlacedByPerson: true)

    return try Sample.diagram(notes: [note])
  }

  private static func diagram(withShapeSized size: Size) throws(DiagramError) -> Diagram {
    var shape = try Sample.shape("a")
    shape.size = size

    return try Sample.diagram(shapes: [shape])
  }

  /// The sample colour with one component, by index red, green, blue, opacity, replaced.
  private static func color(
    component: Int,
    value: Double,
  ) -> DiagramColor {
    var color = Sample.color
    switch component {
    case 0:
      color.red = value
    case 1:
      color.green = value
    case 2:
      color.blue = value
    default:
      color.opacity = value
    }
    return color
  }
}
