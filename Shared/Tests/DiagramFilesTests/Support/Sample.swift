import CoreDiagram
import CoreGeometry
import CorePresets
import DiagramFiles
import Foundation
import Testing

/// Sample diagrams and file text, made only through public interfaces.
enum Sample {
  static let ink = DiagramColor(
    red: 0.2,
    green: 0.4,
    blue: 0.6,
    opacity: 1,
  )

  static func identifier(_ text: String) throws(DiagramError) -> ItemIdentifier {
    try ItemIdentifier(validating: text)
  }

  static func stroke(_ pattern: LinePattern) -> DiagramStroke {
    DiagramStroke(
      color: ink,
      width: 1.5,
      pattern: pattern,
    )
  }

  static func shape(
    _ id: String,
    form: ShapeForm,
    icon: DiagramIcon? = nil,
    container: String? = nil,
  ) throws(DiagramError) -> DiagramShape {
    try DiagramShape(
      id: identifier(id),
      form: form,
      title: "Title \(id)",
      subtitle: "",
      detail: "",
      icon: icon,
      fill: ink,
      outline: stroke(.solid),
      cornerRadius: 8,
      badge: nil,
      isCrossedOut: false,
      container: container.map(identifier),
      position: nil,
      size: nil,
      presetName: nil,
    )
  }

  static func connector(
    _ id: String,
    from: String,
    to: String,
    pattern: LinePattern,
  ) throws(DiagramError) -> DiagramConnector {
    try DiagramConnector(
      id: identifier(id),
      from: identifier(from),
      to: identifier(to),
      label: "",
      subtitle: "",
      line: stroke(pattern),
      startHead: nil,
      endHead: .filled,
      badge: nil,
      isCrossedOut: false,
      presetName: nil,
    )
  }

  static let empty = Diagram(
    title: "",
    direction: .down,
  )

  /// A diagram that uses every form, icon, head and pattern, a frame holding shapes, a badge,
  /// a crossed-out item, placed and unplaced positions, a size, and pinned and free notes.
  static func rich() throws(DiagramError) -> Diagram {
    try Diagram(
      title: "Rich sample",
      direction: .right,
      shapes: richShapes(),
      connectors: richConnectors(),
      notes: richNotes(),
    )
  }

  private static func richShapes() throws(DiagramError) -> [DiagramShape] {
    var frame = try shape("system", form: .frame)
    frame.position = DiagramPosition(point: Point(x: -40, y: 12.5), isPlacedByPerson: true)
    frame.size = Size(width: 640, height: 480)
    frame.detail = "Holds the services / and their stores"

    var api = try shape("api", form: .rectangle, icon: .hexagon, container: "system")
    api.subtitle = "Swift"
    api.badge = DiagramBadge(text: "NEW", color: ink)
    api.presetName = try PresetName(validating: "service")
    api.position = DiagramPosition(point: Point(x: 10, y: 20), isPlacedByPerson: false)

    var store = try shape("store", form: .ellipse, icon: .cylinder, container: "system")
    store.isCrossedOut = true
    store.outline = stroke(.dashed)

    return try [
      frame,
      api,
      store,
      shape("person", form: .diamond, icon: .person),
      shape("window", form: .rectangle, icon: .window),
      shape("tray", form: .rectangle, icon: .tray),
      shape("cloud", form: .rectangle, icon: .cloud),
      shape("puzzle", form: .rectangle, icon: .puzzle),
      shape("caption", form: .textOnly),
    ]
  }

  private static func richConnectors() throws(DiagramError) -> [DiagramConnector] {
    var call = try connector("api--store", from: "api", to: "store", pattern: .solid)
    call.label = "reads"
    call.subtitle = "SQL"
    call.startHead = .open
    call.badge = DiagramBadge(text: "CHANGED", color: ink)
    call.presetName = try PresetName(validating: "data")

    var loop = try connector("api--api", from: "api", to: "api", pattern: .dashed)
    loop.isCrossedOut = true
    loop.endHead = .open

    var toFrame = try connector("person--system", from: "person", to: "system", pattern: .dotted)
    toFrame.endHead = nil

    return [call, loop, toFrame]
  }

  private static func richNotes() throws(DiagramError) -> [DiagramNote] {
    try [
      DiagramNote(
        id: identifier("note-1"),
        text: "On a shape",
        pinnedTo: identifier("api"),
        position: nil,
      ),
      DiagramNote(
        id: identifier("note-2"),
        text: "On a connector",
        pinnedTo: identifier("api--store"),
        position: nil,
      ),
      DiagramNote(
        id: identifier("note-3"),
        text: "Free",
        pinnedTo: nil,
        position: DiagramPosition(point: Point(x: 300, y: -7.25), isPlacedByPerson: true),
      ),
    ]
  }

  /// A diagram holding one shape and nothing else.
  static func diagram(holding shape: DiagramShape) throws(DiagramError) -> Diagram {
    try Diagram(
      title: "One",
      direction: .down,
      shapes: [shape],
      connectors: [],
      notes: [],
    )
  }

  /// The diagram's file bytes as text.
  static func text(of diagram: Diagram) throws -> String {
    try #require(String(bytes: DiagramFile.encode(diagram), encoding: .utf8))
  }

  /// The decoded result of the encoded diagram.
  static func roundTrip(_ diagram: Diagram) throws -> Diagram {
    try DiagramFile.decode(DiagramFile.encode(diagram))
  }

  static let colorText = #"{"red":0.2,"green":0.4,"blue":0.6,"opacity":1}"#

  static let strokeText = #"{"color":"# + colorText + #","width":1,"pattern":"solid"}"#

  /// A small valid shape in file text, with extra fields spliced in.
  static func shapeText(
    _ extra: String = "",
    id: String = "a",
    fill: String = colorText,
  ) -> String {
    #"{"id":""# + id + #"","form":"rectangle","cornerRadius":4,"fill":"# + fill
      + #","outline":"# + strokeText + extra + "}"
  }

  /// A small valid connector from shape a to itself in file text, with extra fields spliced in.
  static func connectorText(_ extra: String = "") -> String {
    #"{"id":"c","from":"a","to":"a","line":"# + strokeText + extra + "}"
  }

  /// A whole file in file text, with the given lists and extra top-level fields.
  static func fileText(
    shapes: [String] = [],
    connectors: [String] = [],
    extra: String = "",
    format: String = "2",
    direction: String = #""down""#,
  ) -> Data {
    let shapeList = shapes.joined(separator: ",")
    let connectorList = connectors.joined(separator: ",")
    return Data(
      (#"{"format":\#(format),"title":"T","direction":\#(direction),"# +
        #""shapes":[\#(shapeList)],"connectors":[\#(connectorList)],"notes":[]\#(extra)}"#).utf8,
    )
  }
}
