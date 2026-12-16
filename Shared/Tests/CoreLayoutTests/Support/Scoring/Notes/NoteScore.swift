/// How the notes of a diagram are placed, counted note by note in the diagram's order.
struct NoteScore: Equatable, Sendable {
  /// Each note's count.
  let notes: [NoteCount]

  /// Notes with no spot beside their item that covers no wall.
  var noRoom: Int {
    notes.count(where: \.hasNoRoom)
  }

  /// The rules each note breaks.
  var brokenRules: [[NoteRule]] {
    notes.map(\.brokenRules)
  }

  /// Notes that break any rule.
  var notesBreakingRules: Int {
    notes.count { note in
      !note.brokenRules.isEmpty
    }
  }
}
