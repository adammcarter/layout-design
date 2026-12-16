import CoreBehaviour
import Testing

/// The grid's step, and how many steps apart its dots stand at a zoom.
struct CanvasGridTests {
  @Test
  func `the canvas's grid has a dot every 20 units of the scene`() {
    #expect(CanvasGrid.standard.step == 20)
  }

  @Test(
    arguments: [
      (0.1, 8),
      (0.1249, 8),
      (0.125, 4),
      (0.2499, 4),
      (0.25, 2),
      (0.4999, 2),
      (0.5, 1),
      (1.0, 1),
      (4.0, 1),
    ],
  )
  func `dots closer than 10 points on screen are thinned to every 2nd, 4th, 8th dot`(
    zoom: Double,
    steps: Int,
  ) {
    #expect(CanvasGrid.standard.stepsBetweenDots(atZoom: zoom) == steps)
    #expect(CanvasGrid.standard.spacing(atZoom: zoom) == 20 * Double(steps))
  }

  @Test(arguments: [0.05, 0.1, 0.17, 0.25, 0.33, 0.5, 0.75, 1, 2, 4, 8])
  func `the dots shown stand 10 to 20 points apart on screen, or every dot shows`(zoom: Double) {
    let grid = CanvasGrid.standard

    let onScreen = grid.spacing(atZoom: zoom) * zoom

    #expect(onScreen >= CanvasGrid.closestSpacing)
    if grid.stepsBetweenDots(atZoom: zoom) > 1 {
      #expect(onScreen < CanvasGrid.closestSpacing * 2)
    }
  }

  @Test(arguments: [0, -1, Double.nan, Double.infinity])
  func `a zoom that is not a positive number shows every dot`(zoom: Double) {
    #expect(CanvasGrid.standard.stepsBetweenDots(atZoom: zoom) == 1)
  }
}
