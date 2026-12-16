// Sealed: written before any placing code existed, by a subagent, and not read by the lead.
// Judged once, when the placer is frozen. Nothing places notes on these before then.
extension NoteSamples {
  /// The first held-out notes.
  static let heldOutFirst: [String: [NotePin]] = [
    "hub": [.box(5, height: 80), .box(5, height: 44), .link(9, height: 62)],
    "big30": [.box(0, height: 62), .box(3, height: 98), .link(10, height: 44)],
    "nestedDeep": [.box(4, height: 62), .box(5, height: 44)],
    "groupToGroup": [.box(3, height: 80), .link(2, height: 44)],
    "bigGrouped": [.box(13, height: 62), .link(19, height: 44)],
    "orderingSystem": [.box(12, height: 80), .link(21, height: 62)],
    "pipeline": [.box(9, height: 62)],
  ]
}
