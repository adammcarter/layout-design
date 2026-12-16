import MermaidRender

/// Draws every text as the mock does, and moves the clock on by `step` for each one, as if each
/// took that long.
final class SlowMermaidRenderer: MermaidRendering {
  let drawer = MockMermaidRenderer()
  private let clock: SteppingClock
  private let step: Duration

  init(
    clock: SteppingClock,
    step: Duration,
  ) {
    self.clock = clock
    self.step = step
  }

  func render(
    _ source: String,
    appearance: MermaidAppearance,
  ) async throws(MermaidRenderError) -> MermaidPicture {
    clock.advance(by: step)
    return try await drawer.render(source, appearance: appearance)
  }
}
