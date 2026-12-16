// Where today's library puts each sample's boxes, frozen on 2026-12-08: plugin 0.3.1 at fd7df10,
// elkjs 0.12.2,
// with the options of its web/layout.js (layered, 40 between boxes and between ranks, labels
// in the middle of their links). Output hash c0a2fa895398bfc5. The script that made these files is
// not kept in this project: the numbers are the record, and nothing of the old plugin is
// read when the tests run.
extension LayoutSample {
  /// The samples the layout may be tuned on.
  static let tuned: [LayoutSample] = [
    .chain,
    .fanOut,
    .skips,
    .cycle,
    .twoParts,
    .checkout,
    .big25,
  ]

  /// The samples that were kept unseen while the layout was first tuned. They were judged
  /// once, when it was frozen, and are regression samples since.
  static let heldOut: [LayoutSample] = [
    .pipeline,
    .mesh,
    .hub,
    .big30,
  ]
}
