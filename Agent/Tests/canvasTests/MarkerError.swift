/// Thrown by the marker commands, so a test sees which arm of `Canvas.dispatch` ran.
enum MarkerError: Error, Equatable {
  case ranAsyncArm
  case ranSyncArm
}
