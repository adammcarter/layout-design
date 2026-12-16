import CoreDiagram
import CorePresets

extension ChangeSummary {
  // MARK: - Boxes

  static func shapeLines(_ difference: DiagramDifference) -> [String] {
    let added = difference.shapes.added.map { shape in
      let place = shape.container.map { container in " in \(container.rawValue)" } ?? ""
      return "added \(DiagramReadout.kind(of: shape)) \(named(shape))\(place)"
    }
    let removed = difference.shapes.removed.map { shape in
      "removed \(DiagramReadout.kind(of: shape)) \(named(shape))" + companions(
        arrows: difference.connectorsRemoved(withShape: shape.id).count,
        notes: difference.notesRemoved(with: shape.id).count,
      )
    }
    let changed = difference.shapes.changed.compactMap { change -> String? in
      let parts = shapeParts(change)
      if let renaming = renaming(change), parts == [renaming] {
        return "renamed \(named(change.before)) to \(quotedOrNone(change.after.title))"
      }
      return parts.isEmpty ? nil : "changed \(named(change.before)): " + parts
        .joined(separator: ", ")
    }
    return added + removed + changed
  }

  private static func shapeParts(_ change: ItemChange<DiagramShape>) -> [String] {
    let (before, after) = (change.before, change.after)
    var parts: [String] = []
    if let renaming = renaming(change) {
      parts.append(renaming)
    }

    var styles: [String] = []
    let kinds = (DiagramReadout.kind(of: before), DiagramReadout.kind(of: after))
    if kinds.0 != kinds.1 {
      styles.append("kind " + fromTo(kinds.0, kinds.1))
    }
    if before.subtitle != after.subtitle {
      parts.append("tech " + fromTo(quotedOrNone(before.subtitle), quotedOrNone(after.subtitle)))
    }
    if before.detail != after.detail {
      parts
        .append(after.detail
          .isEmpty ? "description removed" : "description \(quoted(after.detail))")
    }
    let statuses = (
      status(of: BadgePreset(describing: before)),
      status(of: BadgePreset(describing: after)),
    )
    if statuses.0 != statuses.1 {
      styles.append("status " + fromTo(statuses.0, statuses.1))
    }
    let colours = (colour(of: before), colour(of: after))
    if colours.0 != colours.1 {
      styles.append("colour " + fromTo(colours.0, colours.1))
    }
    if styles.isEmpty, change.parts.contains(.style) {
      styles.append("restyled")
    }
    parts += styles

    if before.container != after.container {
      parts.append(groupMove(from: before.container, to: after.container))
    }
    return parts
  }

  /// The rename part of a box's change, or nil when its name stayed: the new name only, as the
  /// line names the box by its old one.
  private static func renaming(_ change: ItemChange<DiagramShape>) -> String? {
    guard change.before.title != change.after.title else {
      return nil
    }

    return "renamed to \(quotedOrNone(change.after.title))"
  }

  private static func groupMove(
    from before: ItemIdentifier?,
    to after: ItemIdentifier?,
  ) -> String {
    switch (before, after) {
    case let (nil, .some(group)):
      "moved into \(group.rawValue)"
    case let (.some(group), nil):
      "moved out of \(group.rawValue)"
    case let (.some(old), .some(new)):
      "moved from \(old.rawValue) into \(new.rawValue)"
    case (nil, nil):
      "stayed where it was"
    }
  }

  private static func named(_ shape: DiagramShape) -> String {
    shape.title.isEmpty ? shape.id.rawValue : "\(shape.id.rawValue) \(quoted(shape.title))"
  }

  private static func status(of badge: BadgePreset?) -> String {
    badge?.word ?? "existing"
  }

  private static func colour(of shape: DiagramShape) -> String {
    ColorName(describing: shape)?.word ?? "default"
  }

  // MARK: - Arrows

  static func connectorLines(_ difference: DiagramDifference) -> [String] {
    let removedWithShapes = Set(difference.shapes.removed.flatMap { shape in
      difference.connectorsRemoved(withShape: shape.id).map(\.id)
    })
    let added = difference.connectors.added.map { connector in
      let label = connector.label.isEmpty ? "" : " \(quoted(connector.label))"
      return "added \(kind(of: connector)) arrow \(connector.id.rawValue)\(label)"
    }
    let removed = difference.connectors.removed.filter { connector in
      !removedWithShapes.contains(connector.id)
    }.map { connector in
      "removed arrow \(connector.id.rawValue)"
        + companions(arrows: 0, notes: difference.notesRemoved(with: connector.id).count)
    }
    let changed = difference.connectors.changed.compactMap { change -> String? in
      let parts = connectorParts(change)
      return parts.isEmpty
        ? nil
        : "changed arrow \(change.after.id.rawValue): " + parts.joined(separator: ", ")
    }
    return added + removed + changed
  }

  private static func connectorParts(_ change: ItemChange<DiagramConnector>) -> [String] {
    let (before, after) = (change.before, change.after)
    var parts: [String] = []
    if before.from != after.from || before.to != after.to {
      let now = fromTo(after.from.rawValue, after.to.rawValue)
      parts.append("re-pointed \(now) (was \(fromTo(before.from.rawValue, before.to.rawValue)))")
    }
    if before.label != after.label {
      parts.append("relabelled \(quotedOrNone(before.label)) to \(quotedOrNone(after.label))")
    }
    if before.subtitle != after.subtitle {
      parts.append("tech " + fromTo(quotedOrNone(before.subtitle), quotedOrNone(after.subtitle)))
    }

    var styles: [String] = []
    let kinds = (kind(of: before), kind(of: after))
    if kinds.0 != kinds.1 {
      styles.append("kind " + fromTo(kinds.0, kinds.1))
    }
    let statuses = (
      status(of: BadgePreset(describing: before)),
      status(of: BadgePreset(describing: after)),
    )
    if statuses.0 != statuses.1 {
      styles.append("status " + fromTo(statuses.0, statuses.1))
    }
    let heads = (ends(of: before), ends(of: after))
    if heads.0 != heads.1 {
      styles.append("arrows " + fromTo(heads.0, heads.1))
    }
    if styles.isEmpty, change.parts.contains(.style) {
      styles.append("restyled")
    }
    return parts + styles
  }

  private static func kind(of connector: DiagramConnector) -> String {
    ConnectorPreset(describing: connector)?.word ?? ConnectorPreset.plain.word
  }

  private static func ends(of connector: DiagramConnector) -> String {
    ConnectorEnds(describing: connector)?.word ?? ConnectorEnds.end.word
  }

  // MARK: - Notes

  static func noteLines(_ difference: DiagramDifference) -> [String] {
    let removedItems = difference.shapes.removed.map(\.id) + difference.connectors.removed.map(\.id)
    let removedWithItems = Set(removedItems.flatMap { item in
      difference.notesRemoved(with: item).map(\.id)
    })
    let added = difference.notes.added.map { note in
      let about = note.pinnedTo.map { target in " about \(target.rawValue)" } ?? ""
      return "added \(note.id.rawValue) \(quoted(note.text))\(about)"
    }
    let removed = difference.notes.removed.filter { note in
      !removedWithItems.contains(note.id)
    }.map { note in
      "removed \(note.id.rawValue) \(quoted(note.text))"
    }
    let changed = difference.notes.changed.compactMap { change -> String? in
      let parts = noteParts(change.before, change.after)
      return parts.isEmpty
        ? nil
        : "changed \(change.after.id.rawValue): " + parts.joined(separator: ", ")
    }
    return added + removed + changed
  }

  private static func noteParts(
    _ before: DiagramNote,
    _ after: DiagramNote,
  ) -> [String] {
    var parts: [String] = []
    if before.text != after.text {
      parts.append("text \(quoted(after.text))")
    }
    switch (before.pinnedTo, after.pinnedTo) {
    case let (old, new) where old == new:
      break
    case let (.some(old), .some(new)):
      parts.append("now about \(new.rawValue) (was \(old.rawValue))")
    case let (nil, .some(new)):
      parts.append("now about \(new.rawValue)")
    case (.some, nil):
      parts.append("now free")
    case (nil, nil):
      break
    }
    return parts
  }
}
