import CoreBehaviour
import CoreDiagram
import CoreGeometry
@testable import CanvasView

/// A drawing like the ones filmed: 60 boxes in six groups of ten, joined by 80 labelled arrows,
/// each box sized to its name.
enum BigDiagram {
  /// The drawing, with the boxes of the indices given renamed to a longer name.
  static func diagram(renaming renamed: Set<Int> = []) throws -> Diagram {
    let groups = try groups()
    return try Diagram(
      title: "Big",
      direction: .down,
      shapes: groups + boxes(in: groups, renaming: renamed),
      connectors: arrows(),
      notes: [],
    )
  }

  /// Six groups, one to a row of ten boxes, each wrapping what it holds.
  private static func groups() throws -> [DiagramShape] {
    try (0 ..< 6).map { row in
      try DiagramShape(
        id: ItemIdentifier(validating: "row\(row)"),
        form: .frame,
        title: "Row \(row)",
        subtitle: "",
        detail: "",
        icon: nil,
        fill: nil,
        outline: DiagramStroke(color: nil, width: 1, pattern: .solid),
        cornerRadius: 12,
        badge: nil,
        isCrossedOut: false,
        container: nil,
        position: nil,
        size: nil,
        presetName: nil,
      )
    }
  }

  /// Sixty boxes with a cloud each, ten to a row, each in its row's group, sized to its name.
  private static func boxes(
    in groups: [DiagramShape],
    renaming renamed: Set<Int>,
  ) throws -> [DiagramShape] {
    try (0 ..< 60).map { index in
      try DiagramShape(
        id: ItemIdentifier(validating: "box\(index)"),
        form: .rectangle,
        title: renamed.contains(index) ? "box\(index) renamed" : "box\(index)",
        subtitle: "",
        detail: "",
        icon: .cloud,
        fill: nil,
        outline: DiagramStroke(color: nil, width: 1, pattern: .solid),
        cornerRadius: 12,
        badge: nil,
        isCrossedOut: false,
        container: groups[index / 10].id,
        position: DiagramPosition(
          point: Point(x: Double(index % 10) * 180, y: Double(index / 10) * 160),
          isPlacedByPerson: true,
        ),
        size: nil,
        presetName: nil,
      )
    }
  }

  /// Eighty arrows labelled "calls": each box to the next in its row, then to the one below.
  private static func arrows() throws -> [DiagramConnector] {
    let across = (0 ..< 60).filter { index in
      index % 10 < 9
    }
    .map { index in
      (index, index + 1)
    }
    let down = (0 ..< 50).map { index in
      (index, index + 10)
    }
    return try (across + down).prefix(80).map { start, end in
      try DiagramConnector(
        id: ItemIdentifier(validating: "box\(start)--box\(end)"),
        from: ItemIdentifier(validating: "box\(start)"),
        to: ItemIdentifier(validating: "box\(end)"),
        label: "calls",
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
}
