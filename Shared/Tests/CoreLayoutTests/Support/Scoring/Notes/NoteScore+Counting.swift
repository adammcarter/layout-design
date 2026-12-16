import CoreGeometry

extension NoteScore {
  /// Counts a placement of the scene's notes: one origin per note, in the notes' order; none
  /// when the origins are not one per note. Each note's card is a wall for the cards after
  /// it, though not for their pins, and its pin a line.
  init?(
    scene: NoteScene,
    origins: [Point],
  ) {
    guard origins.count == scene.notes.count else {
      return nil
    }

    let lanes = scene.lanes
    let todaySpots = scene.todaySpots(placedAt: origins)
    let lines = scene.lines.map(Stretch.stretches(of:))
    let borders = scene.borders.map(NoteSurroundings.outline(of:))
    var cards: [Rect] = []
    var pins: [Stretch] = []
    var counts: [NoteCount] = []
    for (index, origin) in origins.enumerated() {
      let note = scene.notes[index]
      let card = Rect(origin: origin, size: note.size)
      let around = NoteSurroundings(
        walls: scene.walls.filter { $0 != note.frame },
        cards: cards,
        lines: lines,
        pins: pins,
        borders: borders,
        anchor: note.frame,
        lane: lanes[index],
      )
      counts.append(around.count(card, today: todaySpots[index]))
      cards.append(card)
      if let pin = around.pin(of: card) {
        pins.append(pin)
      }
    }

    self.init(notes: counts)
  }
}
