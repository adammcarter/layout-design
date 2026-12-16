import CoreDiagram

/// What remove_items removed, told per id asked for: a group keeps what it held, and a box or
/// arrow names what went with it. Each id is told once, and an id asked for is never told as
/// having gone with another.
enum RemovalReport {
  static func sentence(
    diagram name: String,
    asked identifiers: [ItemIdentifier],
    difference: DiagramDifference,
  ) -> String {
    var told = Set(identifiers)
    var entries: [String] = []
    for identifier in identifiers {
      let arrows = difference.connectorsRemoved(withShape: identifier).map(\.id)
        .filter { arrow in
          !told.contains(arrow)
        }
      told.formUnion(arrows)
      let notes = difference.notesRemoved(with: identifier).map(\.id)
        .filter { note in
          !told.contains(note)
        }
      told.formUnion(notes)

      var entry = identifier.rawValue
      if difference.shapes.removed.contains(where: { $0.id == identifier && $0.form == .frame }) {
        entry += ", a group; what it held stays"
      }

      let went = [list(arrows, "the arrow", "the arrows"), list(notes, "the note", "the notes")]
        .compactMap(\.self)
      if !went.isEmpty {
        entry += ", and with it " + went.joined(separator: " and ")
      }
      entries.append(entry)
    }

    return "Removed from \(name): " + entries.joined(separator: "; ") + "."
  }

  private static func list(
    _ identifiers: [ItemIdentifier],
    _ one: String,
    _ many: String,
  ) -> String? {
    guard !identifiers.isEmpty else {
      return nil
    }

    let names = identifiers.map(\.rawValue).joined(separator: ", ")
    return "\(identifiers.count == 1 ? one : many) \(names)"
  }
}
