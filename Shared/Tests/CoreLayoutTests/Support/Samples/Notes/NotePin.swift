import CoreGeometry

/// A note of a sample: what it is pinned to, and the size of its card.
struct NotePin: Hashable, Sendable {
  /// Every card's width, as the app draws it.
  static let width = 220.0

  let item: NoteItem
  let size: Size

  /// A note pinned to a box or a group, by its place in the sample's list.
  static func box(
    _ place: Int,
    height: Double,
  ) -> NotePin {
    NotePin(item: .box(place), size: Size(width: width, height: height))
  }

  /// A note pinned to a link, by its place in the sample's links.
  static func link(
    _ place: Int,
    height: Double,
  ) -> NotePin {
    NotePin(item: .link(place), size: Size(width: width, height: height))
  }
}
