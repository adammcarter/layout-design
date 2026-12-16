import CoreGeometry

extension NoteSurroundings {
  /// The step of the grid of spots searched.
  static let step = 4.0

  /// The room beside the item for a card of the given size: every spot beside it on a grid
  /// of 4, from the item's near corner less the card and 160 to its far corner and 160, and
  /// the extra spots given. Says only whether such spots exist, never where. Crowding is
  /// looked at only on spots already wholly clear.
  func room(
    for size: Size,
    alsoAt extras: [Point],
  ) -> NoteRoom {
    let near = near(searchArea(for: size))
    var hasWallFreeSpot = false
    var hasClearSpot = false
    for origin in extras + near.grid(for: size) {
      let card = Rect(origin: origin, size: size)
      guard near.isBeside(card), near.wallsUnder(card) == 0 else {
        continue
      }

      hasWallFreeSpot = true
      guard near.isClear(card) else {
        continue
      }

      hasClearSpot = true
      if near.crowding(card) == 0 {
        return NoteRoom(hasWallFreeSpot: true, hasClearSpot: true, hasUncrowdedClearSpot: true)
      }
    }

    return NoteRoom(
      hasWallFreeSpot: hasWallFreeSpot,
      hasClearSpot: hasClearSpot,
      hasUncrowdedClearSpot: false,
    )
  }

  /// Every origin on the grid, row by row.
  private func grid(for size: Size) -> [Point] {
    let lefts = Array(
      stride(
        from: anchor.minX - size.width - Self.farthest,
        through: anchor.maxX + Self.farthest,
        by: Self.step,
      ),
    )
    let tops = stride(
      from: anchor.minY - size.height - Self.farthest,
      through: anchor.maxY + Self.farthest,
      by: Self.step,
    )

    return tops.flatMap { top in
      lefts.map { left in
        Point(x: left, y: top)
      }
    }
  }

  /// The rectangle every searched card and its pin lie in, with room round it for what
  /// crowds a card.
  private func searchArea(for size: Size) -> Rect {
    let margin = Self.farthest + Self.step + Self.breathingRoom
    return anchor.insetBy(
      horizontal: -(size.width + margin),
      vertical: -(size.height + margin),
    )
  }

  /// Whether the rectangle meets the area, touching included.
  private static func reaches(
    _ rect: Rect,
    into area: Rect,
  ) -> Bool {
    rect.minX <= area.maxX && area.minX <= rect.maxX
      && rect.minY <= area.maxY && area.minY <= rect.maxY
  }

  /// The same surroundings with only what reaches into the area kept, for speed.
  private func near(_ area: Rect) -> NoteSurroundings {
    NoteSurroundings(
      walls: walls.filter { wall in
        Self.reaches(wall, into: area)
      },
      cards: cards.filter { card in
        Self.reaches(card, into: area)
      },
      lines: lines.filter { stretches in
        stretches.contains { stretch in
          stretch.runs(through: area)
        }
      },
      pins: pins.filter { pin in
        pin.runs(through: area)
      },
      borders: borders.filter { outline in
        outline.contains { side in
          side.runs(through: area)
        }
      },
      anchor: anchor,
      lane: lane,
    )
  }
}
