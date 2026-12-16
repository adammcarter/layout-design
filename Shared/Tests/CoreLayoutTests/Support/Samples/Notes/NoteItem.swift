/// What a note is pinned to: a box or a group by its place in the sample's list, or a link by
/// its place in the sample's links.
enum NoteItem: Hashable, Sendable {
  case box(Int)
  case link(Int)
}
