/// How much room Tidy Up's block must keep from what stays round it.
enum TidyRoom {
  /// The box gap from every box and group, and the notes' own room from every card.
  case full

  /// None: the block may touch what stays but not overlap it.
  case touching
}
