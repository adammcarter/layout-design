import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Diagrams for where Tidy Up puts a tidied selection among what surrounds it.
enum TidyRoomSample {
  /// Boxes `a` and `b`, 100 by 40, placed by a person overlapping: `a` at the point and `b`
  /// 30 across and 10 down from it, joined by `a--b` with no label, each in the container if
  /// any; then the other shapes and the notes, flowing the given way. Tidied, `a` and `b` are a
  /// row 240 by 40 flowing right and a column 100 by 120 flowing down.
  static func pair(
    _ direction: FlowDirection,
    at point: Point = Point(x: 200, y: 200),
    container: String? = nil,
    others: [DiagramShape] = [],
    notes: [DiagramNote] = [],
  ) throws -> Diagram {
    let size = Size(width: 100, height: 40)
    return try Diagram(
      title: "Pair",
      direction: direction,
      shapes: others + [
        Sample.shape("a", at: point, size: size, container: container),
        Sample.shape(
          "b",
          at: Point(x: point.x + 30, y: point.y + 10),
          size: size,
          container: container,
        ),
      ],
      connectors: [Sample.connector("a--b", from: "a", to: "b")],
      notes: notes,
    )
  }

  /// A box 100 by 40 placed by a person at the point, in the container if any.
  static func box(
    _ name: String,
    x: Double,
    y: Double,
    width: Double = 100,
    container: String? = nil,
  ) throws -> DiagramShape {
    try Sample.shape(
      name,
      at: Point(x: x, y: y),
      size: Size(width: width, height: 40),
      container: container,
    )
  }

  /// A wrapping group with no place or size of its own.
  static func group(_ name: String) throws -> DiagramShape {
    try Sample.shape(name, form: .frame)
  }

  /// A frame of its own size placed by a person at the origin.
  static func sizedGroup(
    _ name: String,
    width: Double,
    height: Double,
  ) throws -> DiagramShape {
    try Sample.shape(
      name,
      form: .frame,
      at: Point(x: 0, y: 0),
      size: Size(width: width, height: height),
    )
  }

  /// The pair flowing right among a grid of boxes 100 by 40, 30 apart across and 20 down,
  /// with only the boxes under the pair itself left out, so that every spot near overlaps some
  /// box.
  static func denseGrid() throws -> Diagram {
    try pair(
      .right,
      others: grid(rowStep: 60, rows: 30, hole: Rect(x: 200, y: 200, width: 130, height: 50)),
    )
  }

  /// The pair flowing right among a grid of boxes 100 by 40, 30 apart across and 10 down, with
  /// the boxes within 5 of the row centred on the pair left out: that spot overlaps nothing,
  /// though boxes stand 15 above it, and no spot near keeps the box gap.
  static func crowdedGrid() throws -> Diagram {
    try pair(
      .right,
      others: grid(rowStep: 50, rows: 36, hole: Rect(x: 135, y: 195, width: 260, height: 60)),
    )
  }

  /// Boxes 100 by 40 in columns 130 apart from x -1360 and rows the step apart from y -700,
  /// leaving out each that overlaps the hole.
  static func grid(
    rowStep: Double,
    rows: Int,
    hole: Rect,
  ) throws -> [DiagramShape] {
    var grid: [DiagramShape] = []
    for column in 0 ..< 24 {
      for row in 0 ..< rows {
        let x = -1360 + Double(column) * 130
        let y = -700 + Double(row) * rowStep
        if !Rect(x: x, y: y, width: 100, height: 40).intersects(hole) {
          try grid.append(box("g\(column)-\(row)", x: x, y: y))
        }
      }
    }
    return grid
  }

  /// The case measured in the app: `a` (120 by 44) and `b` (121 by 60) piled at the same
  /// top-left, joined by `a--b`, flowing right; a wrapping group `edge` holding `gateway`
  /// (136 by 60) whose frame starts 70 to the right of the pile; `gateway`'s note `note-1`
  /// placed by the layout with its card 3 below the pile's bottom edge and under its width;
  /// open room left and above.
  static func measured() throws -> Diagram {
    try Diagram(
      title: "Measured",
      direction: .right,
      shapes: [
        group("edge"),
        Sample.shape(
          "gateway",
          at: Point(x: 416, y: 289),
          size: Size(width: 136, height: 60),
          container: "edge",
        ),
        Sample.shape("a", at: Point(x: 210, y: 289), size: Size(width: 120, height: 44)),
        Sample.shape("b", at: Point(x: 209, y: 289), size: Size(width: 121, height: 60)),
      ],
      connectors: [Sample.connector("a--b", from: "a", to: "b")],
      notes: [
        DiagramNote(
          id: Sample.identifier("note-1"),
          text: "Rate limits live here",
          pinnedTo: Sample.identifier("gateway"),
          position: DiagramPosition(point: Point(x: 256, y: 352), isPlacedByPerson: false),
        ),
      ],
    )
  }

  /// The gap between two rectangles, the wider of across and down; below 0 when they overlap.
  static func gap(
    between first: Rect,
    and second: Rect,
  ) -> Double {
    max(
      max(first.minX - second.maxX, second.minX - first.maxX),
      max(first.minY - second.maxY, second.minY - first.maxY),
    )
  }

  /// The diagram moved across and down by the amounts: every shape and note with a place.
  static func shifted(
    _ diagram: Diagram,
    by across: Double,
    _ down: Double,
  ) throws -> Diagram {
    let shapes = diagram.shapes.compactMap { shape -> DiagramEdit? in
      shape.position.map { position in
        .move(
          shape.id,
          to: DiagramPosition(
            point: Point(x: position.point.x + across, y: position.point.y + down),
            isPlacedByPerson: position.isPlacedByPerson,
          ),
        )
      }
    }
    let notes = diagram.notes.compactMap { note -> DiagramEdit? in
      note.position.map { position in
        .move(
          note.id,
          to: DiagramPosition(
            point: Point(x: position.point.x + across, y: position.point.y + down),
            isPlacedByPerson: position.isPlacedByPerson,
          ),
        )
      }
    }
    return try diagram.applying(shapes + notes)
  }

  /// The layouts round `a` and `b` that Tidy Up's placement is pinned on, by name; any other
  /// name is the pair alone flowing right.
  static let layouts: [String: @Sendable () throws -> Diagram] = [
    "the owner's: a group just to the right, a note below": {
      try TidyRoomSample.pair(
        .right,
        others: [
          TidyRoomSample.group("edge"),
          TidyRoomSample.box("gateway", x: 430, y: 200, container: "edge"),
        ],
        notes: [Sample.note("note-1", at: Point(x: 150, y: 330))],
      )
    },
    "blocked on the right": {
      try TidyRoomSample.pair(.right, others: [TidyRoomSample.box("o", x: 390, y: 205)])
    },
    "blocked on the left": {
      try TidyRoomSample.pair(.right, others: [TidyRoomSample.box("o", x: 40, y: 205)])
    },
    "blocked above": {
      try TidyRoomSample.pair(.down, others: [TidyRoomSample.box("o", x: 200, y: 100)])
    },
    "blocked below": {
      try TidyRoomSample.pair(.down, others: [TidyRoomSample.box("o", x: 200, y: 310)])
    },
    "a note card near the row but not under it": {
      try TidyRoomSample.pair(.right, notes: [Sample.note("note-1", at: Point(x: 380, y: 270))])
    },
    "two clear anchors at one distance": {
      try Diagram(
        title: "Tie",
        direction: .down,
        shapes: [
          TidyRoomSample.box("a", x: 0, y: 0),
          TidyRoomSample.box("b", x: 300, y: 0),
          TidyRoomSample.box("m", x: 175, y: 0, width: 50),
        ],
        connectors: [Sample.connector("a--b", from: "a", to: "b")],
        notes: [],
      )
    },
    "in a wrapping group whose neighbour is near": {
      try TidyRoomSample.pair(
        .right,
        container: "g",
        others: [TidyRoomSample.group("g"), TidyRoomSample.box("n", x: 430, y: 205)],
      )
    },
    "in a sized group": {
      try TidyRoomSample.pair(
        .right,
        at: Point(x: 20, y: 60),
        container: "holder",
        others: [TidyRoomSample.sizedGroup("holder", width: 600, height: 300)],
      )
    },
    "in a sized group too small for the row": {
      try TidyRoomSample.pair(
        .right,
        at: Point(x: 20, y: 60),
        container: "holder",
        others: [TidyRoomSample.sizedGroup("holder", width: 200, height: 150)],
      )
    },
  ]
}
