// Sealed: written before any placing code existed, by a subagent, and not read by the lead.
// Judged only if the first held-out notes miss and something is changed.
extension NoteSamples {
  /// The second held-out notes.
  static let heldOutSecond: [String: [NotePin]] = [
    "mesh": [.box(6, height: 62), .box(8, height: 80), .link(13, height: 44)],
    "outwardOnly": [.box(0, height: 62), .box(4, height: 98)],
    "pipeline": [.box(8, height: 62), .link(11, height: 44)],
    "dataPipeline": [
      .box(16, height: 80),
      .box(16, height: 44),
      .box(14, height: 62),
      .link(3, height: 44),
    ],
    "big30": [.box(5, height: 62), .link(36, height: 44)],
    "crossGroup": [.box(6, height: 62)],
  ]
}
