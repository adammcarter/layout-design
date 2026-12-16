/// What lies under a rectangle along one row of spots, and what comes near it, as the change
/// from each column to the next: the running totals are how many walls and cards and how
/// many lines, pins and borders lie under it at each column, and how many of any of them come
/// nearer than the breathing room, those under it included. What is near and not under
/// crowds it. The anchor is not counted: a spot beside it, the only kind costed, is 7.5 or
/// more from it, so never over or near it.
struct RoomRow {
  let wallChanges: [Int]
  let softChanges: [Int]
  let nearChanges: [Int]
}
