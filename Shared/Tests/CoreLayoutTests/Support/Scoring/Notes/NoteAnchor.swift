import CoreGeometry

/// One note as the judge sees it: what it is pinned to, the rectangle of that item (a box's
/// or group's frame, a link's label, or a rectangle of no size where a link without a label
/// would put one), and the size of its card.
struct NoteAnchor: Equatable, Sendable {
  let item: NoteItem
  let frame: Rect
  let size: Size
}
