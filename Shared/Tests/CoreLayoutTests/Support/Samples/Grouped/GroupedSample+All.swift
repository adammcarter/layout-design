// Where today's library puts each grouped sample's boxes and groups, frozen on 2026-12-08:
// plugin 0.3.1 at fd7df10, elkjs 0.12.2, with the options of its web/layout.js (layered, groups
// laid out with their boxes, 44 above and 24 beside and below the boxes inside a group) and one
// change: boxes inside a group are kept 40 apart as at the top level, where the library alone
// leaves 20, under the 40 the app keeps between any two boxes. Output hash f735be44d65df311.
// The second held-out pair was made later the same day by the same script, the same library
// version and the same options, appended to the nine; output hash of all eleven 79c8b4a7d0ad5263
// (the nine above unchanged). The script that made these files is not kept in this project: the
// numbers are the record, and nothing of the old plugin is read when the tests run.
extension GroupedSample {
  /// The samples the layout of groups may be tuned on.
  static let tuned: [GroupedSample] = [
    .oneGroup,
    .twoGroups,
    .nested,
    .groupEnds,
    .crossGroup,
  ]

  /// The samples kept unseen while the layout of groups is tuned, to be judged once when it
  /// is frozen.
  static let heldOut: [GroupedSample] = [
    .outwardOnly,
    .nestedDeep,
    .groupToGroup,
    .bigGrouped,
  ]

  /// Two more samples, added on 2026-12-08 after the first verdict spent bigGrouped and kept
  /// unseen until they were judged, once, with the layout of groups frozen at `cebed33`.
  static let heldOutSecond: [GroupedSample] = [
    .orderingSystem,
    .dataPipeline,
  ]
}
