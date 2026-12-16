import CoreGraphics
import Testing
@testable import CanvasView

@MainActor
struct ZoomStepsTests {
  @Test
  func `the stops run from the smallest zoom to the largest, each bigger than the last`() {
    #expect(ZoomSteps.all.first == CanvasScrollView.zoomRange.lowerBound)
    #expect(ZoomSteps.all.last == CanvasScrollView.zoomRange.upperBound)
    #expect(ZoomSteps.all == ZoomSteps.all.sorted())
    #expect(Set(ZoomSteps.all).count == ZoomSteps.all.count)
  }

  @Test
  func `actual size is one of the stops`() {
    #expect(ZoomSteps.all.contains(1))
  }

  @Test(
    arguments: [
      (0.1, 0.25),
      (0.25, 0.5),
      (0.62, 0.75),
      (0.75, 1.0),
      (1.0, 1.25),
      (1.1, 1.25),
      (2.5, 3.0),
      (3.99, 4.0),
    ] as [(CGFloat, CGFloat)],
  )
  func `the next stop up is the first one above the zoom`(
    zoom: CGFloat,
    next: CGFloat,
  ) {
    #expect(ZoomSteps.next(above: zoom) == next)
  }

  @Test(
    arguments: [
      (4.0, 3.0),
      (3.5, 3.0),
      (1.25, 1.0),
      (1.0, 0.75),
      (0.62, 0.5),
      (0.25, 0.1),
      (0.11, 0.1),
    ] as [(CGFloat, CGFloat)],
  )
  func `the next stop down is the last one below the zoom`(
    zoom: CGFloat,
    next: CGFloat,
  ) {
    #expect(ZoomSteps.next(below: zoom) == next)
  }

  @Test(arguments: [4.0, 4.0005, 5.0] as [CGFloat])
  func `there is no stop above the largest zoom`(zoom: CGFloat) {
    #expect(ZoomSteps.next(above: zoom) == nil)
  }

  @Test(arguments: [0.1, 0.0995, 0.05] as [CGFloat])
  func `there is no stop below the smallest zoom`(zoom: CGFloat) {
    #expect(ZoomSteps.next(below: zoom) == nil)
  }

  @Test(
    arguments: [
      (0.1, 0.1),
      (1.0, 1.0),
      (0.9995, 1.0),
      (1.0005, 1.0),
      (4.0, 4.0),
    ] as [(CGFloat, CGFloat)],
  )
  func `a zoom on a stop, or a hair off it, is on that stop`(
    zoom: CGFloat,
    stop: CGFloat,
  ) {
    #expect(ZoomSteps.stop(at: zoom) == stop)
  }

  @Test(arguments: [0.62, 0.91, 1.1, 3.5] as [CGFloat])
  func `a zoom between two stops is on neither`(zoom: CGFloat) {
    #expect(ZoomSteps.stop(at: zoom) == nil)
  }

  @Test
  func `a zoom a hair off a stop counts as on it, so a step always shows`() {
    #expect(ZoomSteps.next(above: 0.9995) == 1.25)
    #expect(ZoomSteps.next(below: 1.0005) == 0.75)
  }
}
