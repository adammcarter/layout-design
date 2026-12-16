extension NoteSamples {
  /// The notes the placer may be tuned on: one to three on each sample the layout was tuned
  /// on, and four to six on the three crowded grouped samples already judged for layout.
  static let tuned: [String: [NotePin]] = tunedPlain.merging(tunedGrouped) { first, _ in
    first
  }

  private static let tunedPlain: [String: [NotePin]] = [
    "chain": [.box(2, height: 62), .link(0, height: 44)],
    "fanOut": [.box(0, height: 80), .box(0, height: 44), .link(3, height: 62)],
    "skips": [.box(0, height: 62), .link(3, height: 44)],
    "cycle": [.box(1, height: 98), .link(4, height: 62)],
    "twoParts": [.box(4, height: 44), .link(0, height: 62)],
    "checkout": [.box(2, height: 98), .link(9, height: 44), .box(6, height: 62)],
    "big25": [.box(2, height: 62), .box(2, height: 44), .link(10, height: 80)],
  ]

  private static let tunedGrouped: [String: [NotePin]] = [
    "oneGroup": [.box(2, height: 62), .box(1, height: 44)],
    "twoGroups": [.box(3, height: 80), .link(1, height: 44), .box(0, height: 62)],
    "nested": [.box(4, height: 62), .box(2, height: 44)],
    "groupEnds": [.box(1, height: 62), .link(4, height: 44)],
    "crossGroup": [.box(2, height: 80), .link(8, height: 62), .box(5, height: 44)],
    "bigGrouped": [
      .box(10, height: 98),
      .box(10, height: 62),
      .box(5, height: 80),
      .box(1, height: 44),
      .link(24, height: 62),
      .link(0, height: 44),
    ],
    "orderingSystem": [
      .box(8, height: 98),
      .box(11, height: 62),
      .box(6, height: 80),
      .link(10, height: 62),
      .link(26, height: 44),
      .box(5, height: 62),
    ],
    "dataPipeline": [
      .box(6, height: 98),
      .box(6, height: 44),
      .box(15, height: 62),
      .box(9, height: 80),
      .link(7, height: 44),
      .link(12, height: 62),
    ],
  ]
}
