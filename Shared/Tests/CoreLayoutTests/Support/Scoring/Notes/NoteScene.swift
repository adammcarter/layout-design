import CoreGeometry

/// Everything the judge of notes needs of one diagram on one set of frames, with its arrows
/// routed: what a card may never cover, what it should not, and each note's item.
struct NoteScene: Equatable, Sendable {
  /// What a card may never cover when there is another way: each box that holds nothing,
  /// each arrow's label and each group's title. The notes' own cards are added in order.
  let walls: [Rect]

  /// Every route's corners, start to end.
  let lines: [[Point]]

  /// Each group's frame, whose outline a card should not lie across.
  let borders: [Rect]

  /// The notes, in the diagram's order.
  let notes: [NoteAnchor]
}
