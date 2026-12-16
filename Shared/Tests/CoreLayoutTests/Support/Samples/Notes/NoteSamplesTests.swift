import Testing

struct NoteSamplesTests {
  /// The tuned samples with four to six notes; every other tuned list has one to three.
  private static let crowded: Set = ["bigGrouped", "orderingSystem", "dataPipeline"]

  private static func heldOut(_ index: Int) -> [String: [NotePin]] {
    index == 0 ? NoteSamples.heldOutFirst : NoteSamples.heldOutSecond
  }

  private static func listsOutOfSize() -> Int {
    NoteSamples.tuned.count { name, pins in
      let range = crowded.contains(name) ? 4 ... 6 : 1 ... 3
      return !range.contains(pins.count)
    }
  }

  @Test
  func `the tuned notes name items their samples have`() {
    let malformed = NoteSamples.malformedNotes(in: NoteSamples.tuned)
    let outOfSize = Self.listsOutOfSize()
    let lists = NoteSamples.tuned.count
    let doubled = NoteSamples.itemsWithSeveralNotes(in: NoteSamples.tuned)

    #expect(malformed == 0)
    #expect(outOfSize == 0)
    #expect(lists == 15)
    #expect(doubled >= 2)
  }

  @Test(arguments: [0, 1])
  func `a held-out list is well formed and pins items no other list pins`(index: Int) {
    let list = Self.heldOut(index)
    let malformed = NoteSamples.malformedNotes(in: list)
    let notes = list.values.reduce(0) { $0 + $1.count }
    let samples = list.count
    let items = NoteSamples.pinnedItems(in: list)
    let sharedWithTuned = items.intersection(NoteSamples.pinnedItems(in: NoteSamples.tuned))
      .count
    let sharedWithOther = items.intersection(
      NoteSamples.pinnedItems(in: Self.heldOut(1 - index)),
    ).count

    #expect(malformed == 0)
    #expect((12 ... 16).contains(notes))
    #expect(samples >= 6)
    #expect(sharedWithTuned == 0)
    #expect(sharedWithOther == 0)
  }

  @Test(arguments: [true, false])
  func `today's spots leave the tuned notes over walls and breaking rules`(isArranged: Bool) {
    let baseline = NoteBaseline.ofTuned(isArranged: isArranged)
    let recorded = isArranged
      ? NoteBaseline(
        notes: 94,
        overWall: 65,
        breakingRules: 77,
        noRoom: 0,
        brokenNotBeside: 0,
        brokenOverWall: 65,
        brokenNotClear: 75,
        brokenCrowded: 76,
        brokenMovedFromToday: 0,
      )
      : NoteBaseline(
        notes: 94,
        overWall: 57,
        breakingRules: 77,
        noRoom: 0,
        brokenNotBeside: 0,
        brokenOverWall: 57,
        brokenNotClear: 73,
        brokenCrowded: 71,
        brokenMovedFromToday: 0,
      )

    #expect(baseline == recorded)
  }
}
