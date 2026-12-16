import Testing
@testable import canvas

/// `Canvas.dispatch` is the one piece of logic the executable owns: which arm runs for a
/// parsed command. Each marker command throws its own error, so a pass proves its arm ran.
struct CanvasTests {
  @Test
  func `an async command runs through the async arm`() async {
    await #expect(throws: MarkerError.ranAsyncArm) {
      try await Canvas.dispatch(AsyncMarkerCommand())
    }
  }

  @Test
  func `a sync command runs through the sync arm`() async {
    await #expect(throws: MarkerError.ranSyncArm) {
      try await Canvas.dispatch(SyncMarkerCommand())
    }
  }
}
