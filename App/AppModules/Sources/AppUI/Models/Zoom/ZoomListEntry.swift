import CanvasView

/// One entry of the list the zoom pill's percentage opens: the zoom stops, a divider, then
/// zoom commands, in Freeform's order.
enum ZoomListEntry: Hashable, Sendable {
  /// A zoom to jump to, ticked while the canvas is on it.
  case stop(Double)
  /// The line between the stops and the commands.
  case divider
  /// A zoom command.
  case command(ZoomCommand)

  /// The list: the ten stops, a divider, Zoom to Selection, then Zoom to Fit.
  @MainActor
  static let all: [Self] = CanvasZoom.stops.map(Self.stop)
    + [.divider, .command(.zoomToSelection), .command(.zoomToFit)]
}
