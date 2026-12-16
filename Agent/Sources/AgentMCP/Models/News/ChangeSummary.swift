import CoreDiagram

/// What the person changed between the diagram a reader last saw and the diagram now, as a few
/// short lines in the agent's words: net, not a log. Items are named by id and name, kinds,
/// statuses and colours by their preset words, and a move never by its coordinates. A change
/// made by layout alone is not told.
enum ChangeSummary {
  /// The most lines told; past it, the last line says how many more there are.
  static let lineLimit = 12

  /// The lines, or none when nothing noticeable changed.
  static func lines(
    from seen: Diagram,
    to now: Diagram,
  ) -> [String] {
    let difference = DiagramDifference(from: seen, to: now)
    guard difference.isNoticeable else {
      return []
    }

    let lines = diagramLines(difference)
      + shapeLines(difference)
      + connectorLines(difference)
      + noteLines(difference)
      + blockLines(difference)
      + placeLines(difference)
      + orderLines(difference)
    return capped(lines)
  }

  /// The lines as one text, each after a dash.
  static func text(_ lines: [String]) -> String {
    lines.map { line in
      "- \(line)"
    }.joined(separator: "\n")
  }

  private static func capped(_ lines: [String]) -> [String] {
    guard lines.count > lineLimit else {
      return lines
    }

    let kept = lines.prefix(lineLimit - 1)
    return kept + ["and \(lines.count - kept.count) more: call get_diagram"]
  }

  private static func diagramLines(_ difference: DiagramDifference) -> [String] {
    var lines: [String] = []
    if let title = difference.titleChange {
      lines.append("retitled the diagram \(quoted(title.before)) to \(quoted(title.after))")
    }
    if let direction = difference.directionChange {
      lines.append("direction from \(word(direction.before)) to \(word(direction.after))")
    }
    return lines
  }

  /// The boxes, notes and Mermaid blocks the person placed somewhere new, and the boxes and
  /// blocks they resized.
  private static func placeLines(_ difference: DiagramDifference) -> [String] {
    let moved = difference.shapes.changed.filter { change in
      change.parts.contains(.moved)
    }.map(\.after.id) + difference.notes.changed.filter { change in
      change.parts.contains(.moved)
    }.map(\.after.id) + difference.figures.changed.filter { change in
      change.parts.contains(.moved)
    }.map(\.after.id)
    let resized = difference.shapes.changed.filter { change in
      change.parts.contains(.size)
    }.map(\.after.id) + difference.figures.changed.filter { change in
      change.parts.contains(.size)
    }.map(\.after.id)

    var lines: [String] = []
    if !moved.isEmpty {
      lines.append("moved " + moved.map(\.rawValue).joined(separator: ", "))
    }
    if !resized.isEmpty {
      lines.append("resized " + resized.map(\.rawValue).joined(separator: ", "))
    }
    return lines
  }

  private static func orderLines(_ difference: DiagramDifference) -> [String] {
    [
      difference.shapes.isReordered ? "reordered the boxes" : nil,
      difference.connectors.isReordered ? "reordered the arrows" : nil,
      difference.notes.isReordered ? "reordered the notes" : nil,
      difference.figures.isReordered ? "reordered the Mermaid blocks" : nil,
    ].compactMap(\.self)
  }

  // MARK: - Words

  /// The text in quotes, cut short when it is long. A title or name comes from the file, so
  /// its line breaks become spaces and its own quotes go, and it cannot end the line or the
  /// quotes early; it is cut at 40 UTF-16 units.
  static func quoted(_ text: String) -> String {
    "\"\(ShownText.excerpt(text, limit: 40))\""
  }

  /// "from" one word "to" another, for a part of an item that changed.
  static func fromTo(
    _ before: String,
    _ after: String,
  ) -> String {
    "from \(before) to \(after)"
  }

  /// The text in quotes, or none when it is empty.
  static func quotedOrNone(_ text: String) -> String {
    text.isEmpty ? "none" : quoted(text)
  }

  /// " and its 2 arrows and 1 note", or nothing when nothing went with an item.
  static func companions(
    arrows: Int,
    notes: Int,
  ) -> String {
    let parts = [
      arrows > 0 ? "\(arrows) \(arrows == 1 ? "arrow" : "arrows")" : nil,
      notes > 0 ? "\(notes) \(notes == 1 ? "note" : "notes")" : nil,
    ].compactMap(\.self)
    return parts.isEmpty ? "" : " and its " + parts.joined(separator: " and ")
  }

  private static func word(_ direction: FlowDirection) -> String {
    direction == .down ? "down" : "right"
  }
}
