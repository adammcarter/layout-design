import CanvasRender

/// The motion of a change from outside: what it removed leaving and what it added arriving, held
/// at its start or playing.
struct CanvasArrival {
  /// Where the motion is: held at its start for one reason or another, or playing.
  enum Phase: Equatable {
    /// Shown at its start, with nothing yet asked of it.
    case heldAtStart
    /// Held at its start until the glide under way ends.
    case awaitingGlide
    /// Held at its start until that start has been drawn: its clock starts from that picture.
    case awaitingFirstDraw
    /// Moving along its seconds.
    case playing
  }

  /// How each item is painted at each moment of the motion.
  let motion: CanvasMotion

  /// Where the motion is.
  var phase = Phase.heldAtStart
}
