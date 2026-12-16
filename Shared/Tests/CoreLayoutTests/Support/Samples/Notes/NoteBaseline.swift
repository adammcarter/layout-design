/// Totals over many scenes of notes placed at the spot each has today.
struct NoteBaseline: Equatable, Sendable {
  var notes = 0
  var overWall = 0
  var breakingRules = 0
  var noRoom = 0
  var brokenNotBeside = 0
  var brokenOverWall = 0
  var brokenNotClear = 0
  var brokenCrowded = 0
  var brokenMovedFromToday = 0

  /// The totals of the tuned notes on every tuned sample, both flows, at today's spots, on
  /// the frames as arranged or as today's library places them; none when a list is malformed.
  static func ofTuned(isArranged: Bool) -> NoteBaseline? {
    var total = NoteBaseline()
    for (name, pins) in NoteSamples.tuned {
      for flowsDown in [true, false] {
        guard
          let scene = NoteSamples.scene(
            named: name,
            pins: pins,
            isArranged: isArranged,
            flowsDown: flowsDown,
          ),
          let score = NoteScore(scene: scene, origins: scene.todaySpots)
        else {
          return nil
        }

        total.notes += score.notes.count
        total.overWall += score.notes.count { $0.wallsUnder > 0 }
        total.breakingRules += score.notesBreakingRules
        total.noRoom += score.noRoom
        total.add(score.brokenRules.flatMap(\.self))
      }
    }

    return total
  }

  /// Adds each broken rule to its own total.
  private mutating func add(_ rules: [NoteRule]) {
    for rule in rules {
      switch rule {
      case .notBeside:
        brokenNotBeside += 1
      case .overWall:
        brokenOverWall += 1
      case .notClear:
        brokenNotClear += 1
      case .crowded:
        brokenCrowded += 1
      case .movedFromToday:
        brokenMovedFromToday += 1
      }
    }
  }
}
