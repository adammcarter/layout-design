extension ChangedParts {
  init(
    from before: DiagramShape,
    to after: DiagramShape,
  ) {
    self = []
    if before.title != after.title
      || before.subtitle != after.subtitle
      || before.detail != after.detail
    {
      insert(.text)
    }
    if Self.hasNewStyle(from: before, to: after) {
      insert(.style)
    }
    if before.container != after.container {
      insert(.structure)
    }
    if before.size != after.size {
      insert(.size)
    }
    formUnion(Self.place(from: before.position, to: after.position))
  }

  init(
    from before: DiagramConnector,
    to after: DiagramConnector,
  ) {
    self = []
    if before.label != after.label || before.subtitle != after.subtitle {
      insert(.text)
    }
    if Self.hasNewStyle(from: before, to: after) {
      insert(.style)
    }
    if before.from != after.from || before.to != after.to {
      insert(.structure)
    }
  }

  init(
    from before: DiagramNote,
    to after: DiagramNote,
  ) {
    self = []
    if before.text != after.text {
      insert(.text)
    }
    if before.pinnedTo != after.pinnedTo {
      insert(.structure)
    }
    formUnion(Self.place(from: before.position, to: after.position))
  }

  init(
    from before: DiagramFigure,
    to after: DiagramFigure,
  ) {
    self = []
    if before.title != after.title || before.source != after.source {
      insert(.text)
    }
    if before.notation != after.notation {
      insert(.structure)
    }
    if before.size != after.size {
      insert(.size)
    }
    formUnion(Self.place(from: before.position, to: after.position))
  }

  private static func hasNewStyle(
    from before: DiagramShape,
    to after: DiagramShape,
  ) -> Bool {
    before.form != after.form
      || before.icon != after.icon
      || before.fill != after.fill
      || before.outline != after.outline
      || before.cornerRadius != after.cornerRadius
      || before.badge != after.badge
      || before.isCrossedOut != after.isCrossedOut
      || before.presetName != after.presetName
  }

  private static func hasNewStyle(
    from before: DiagramConnector,
    to after: DiagramConnector,
  ) -> Bool {
    before.line != after.line
      || before.startHead != after.startHead
      || before.endHead != after.endHead
      || before.badge != after.badge
      || before.isCrossedOut != after.isCrossedOut
      || before.presetName != after.presetName
  }

  /// A person's move when the new position is placed by a person at another point; any
  /// other difference is layout.
  private static func place(
    from before: DiagramPosition?,
    to after: DiagramPosition?,
  ) -> ChangedParts {
    guard before != after else {
      return []
    }

    if let after, after.isPlacedByPerson, after.point != before?.point {
      return .moved
    }

    return .laidOut
  }
}
