/// The canvas's dotted grid: a dot at every multiple of the step, in the scene's own units, so a
/// dot at the scene's origin, and, at a zoom that would crowd them, only every second, fourth,
/// eighth dot and so on, so the dots shown always stand at least `closestSpacing` points apart on
/// screen and the coarse dots are some of the fine ones.
public struct CanvasGrid: Equatable, Sendable {
  /// The grid the canvas shows: a dot every 20 units.
  public static let standard = CanvasGrid(step: 20)

  /// The least room between two dots shown, in points on screen.
  public static let closestSpacing = 10.0

  /// The room between two neighbouring dots of the full grid, in the scene's own units.
  public let step: Double

  /// A grid with a dot at every multiple of the step, in the scene's own units.
  public init(step: Double) {
    self.step = step
  }

  /// How many steps apart the dots shown at the zoom stand: 1, 2, 4, 8 and so on, the fewest that
  /// keep them at least `closestSpacing` points apart on screen. Every dot shows at a zoom that is
  /// not a positive number, or for a step that is not.
  public func stepsBetweenDots(atZoom zoom: Double) -> Int {
    guard zoom.isFinite, zoom > 0, step.isFinite, step > 0 else {
      return 1
    }

    var steps = 1
    while Double(steps) * step * zoom < Self.closestSpacing {
      steps *= 2
    }
    return steps
  }

  /// The room between two neighbouring dots shown at the zoom, in the scene's own units.
  public func spacing(atZoom zoom: Double) -> Double {
    Double(stepsBetweenDots(atZoom: zoom)) * step
  }
}
