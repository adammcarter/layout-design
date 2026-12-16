public extension Diagram {
  /// A readable id for a new shape, free in this diagram.
  ///
  /// It is the title made into an id: ASCII letters lowercased, digits kept, every other run
  /// of characters one hyphen, no hyphen at either end, so "Orders DB" gives `orders-db`.
  /// A title with nothing usable gives `shape`. When that is taken, the first free of
  /// `-2`, `-3` and on is added, and the text is cut so the whole fits 48 characters.
  func newShapeIdentifier(titled title: String) -> ItemIdentifier {
    let slug = IdentifierSlug.slug(title)
    let base = slug.isEmpty ? "shape" : slug

    return firstFreeIdentifier { number in
      IdentifierSlug.candidate(base: base, number: number)
    }
  }

  /// A readable id for a new connector, free in this diagram.
  ///
  /// It is its ends joined by two hyphens, so `web` to `api` gives `web--api`. When that
  /// is taken, the first free of `-2`, `-3` and on is added, and the text is cut so the
  /// whole fits 48 characters.
  func newConnectorIdentifier(
    from: ItemIdentifier,
    to: ItemIdentifier,
  ) -> ItemIdentifier {
    let base = from.rawValue + "--" + to.rawValue

    return firstFreeIdentifier { number in
      IdentifierSlug.candidate(base: base, number: number)
    }
  }

  /// A readable id for a new note, free in this diagram: the first free of `note-1`,
  /// `note-2` and on.
  func newNoteIdentifier() -> ItemIdentifier {
    firstFreeIdentifier { number in
      "note-\(number)"
    }
  }

  /// A readable id for a new figure, free in this diagram.
  ///
  /// With a title that has something usable, it is the title made into an id as
  /// `newShapeIdentifier(titled:)` makes it, with `-2`, `-3` and on when that is taken.
  /// Otherwise it is the fallback made into an id the same way (`figure` when nothing in it is
  /// usable) with the first free of `-1`, `-2` and on, so a fallback of `sketch` gives
  /// `sketch-1`. The text is cut so the whole fits 48 characters.
  func newFigureIdentifier(
    titled title: String,
    fallback: String,
  ) -> ItemIdentifier {
    let slug = IdentifierSlug.slug(title)
    guard slug.isEmpty else {
      return firstFreeIdentifier { number in
        IdentifierSlug.candidate(base: slug, number: number)
      }
    }

    let fallbackSlug = IdentifierSlug.slug(fallback)
    let base = fallbackSlug.isEmpty ? "figure" : fallbackSlug
    return firstFreeIdentifier { number in
      IdentifierSlug.numbered(base: base, number: number)
    }
  }

  /// The first candidate, numbered from 1, that is a well-formed id no item has. A diagram
  /// holds finitely many ids and the candidates differ for every number, so one is free.
  private func firstFreeIdentifier(_ candidate: (Int) -> String) -> ItemIdentifier {
    let taken = Set(
      shapes.map(\.id) + connectors.map(\.id) + notes.map(\.id) + figures.map(\.id),
    )
    var number = 1

    while true {
      if let identifier = try? ItemIdentifier(validating: candidate(number)),
         !taken.contains(identifier)
      {
        return identifier
      }

      number += 1
    }
  }
}
