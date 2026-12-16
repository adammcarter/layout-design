import CanvasRender
import CoreGeometry
import QuartzCore
import Testing

/// A timing curve maps how far along in time a motion is to how far along its change is. The
/// mid-way values pinned here are those of Core Animation's ease-out, ease-in and
/// ease-in-ease-out: the cubic Bézier from (0, 0) to (1, 1) through each one's control points,
/// solved for the time by bisection to within 1e-12, then rounded to five places. The control
/// points themselves are read from Core Animation below.
struct TimingCurveTests {
  @Test(arguments: [
    (0, 0),
    (0.1, 0.16057),
    (0.25, 0.37814),
    (0.5, 0.68464),
    (0.75, 0.90654),
    (0.9, 0.98297),
    (1, 1),
  ] as [(Double, Double)])
  func `ease-out starts fast and comes to rest`(
    time: Double,
    value: Double,
  ) {
    #expect(abs(TimingCurve.easeOut.value(at: time) - value) < 0.00001)
  }

  @Test(arguments: [
    (0, 0),
    (0.25, 0.09346),
    (0.5, 0.31536),
    (0.75, 0.62186),
    (1, 1),
  ] as [(Double, Double)])
  func `ease-in starts slow and leaves fast`(
    time: Double,
    value: Double,
  ) {
    #expect(abs(TimingCurve.easeIn.value(at: time) - value) < 0.00001)
  }

  @Test(arguments: [
    (0, 0),
    (0.25, 0.12916),
    (0.5, 0.5),
    (0.75, 0.87084),
    (1, 1),
  ] as [(Double, Double)])
  func `ease-in-ease-out starts slow, is fastest half way and comes to rest`(
    time: Double,
    value: Double,
  ) {
    #expect(abs(TimingCurve.easeInEaseOut.value(at: time) - value) < 0.00001)
  }

  @Test(arguments: [TimingCurve.easeOut, .easeIn, .easeInEaseOut])
  func `the curve is exactly 0 at its start and exactly 1 at its end`(curve: TimingCurve) {
    #expect(curve.value(at: 0) == 0)
    #expect(curve.value(at: 1) == 1)
  }

  @Test(arguments: [
    (-Double.infinity, 0),
    (-1, 0),
    (-0.001, 0),
    (1.001, 1),
    (5, 1),
    (Double.infinity, 1),
  ] as [(Double, Double)])
  func `a time before the start holds at 0, and one past the end at 1`(
    time: Double,
    held: Double,
  ) {
    for curve in [TimingCurve.easeOut, .easeIn, .easeInEaseOut] {
      #expect(curve.value(at: time) == held)
    }
  }

  @Test(arguments: [
    (TimingCurve.easeOut, CAMediaTimingFunctionName.easeOut),
    (.easeIn, .easeIn),
    (.easeInEaseOut, .easeInEaseOut),
  ])
  func `the control points are Core Animation's own`(
    curve: TimingCurve,
    name: CAMediaTimingFunctionName,
  ) {
    let function = CAMediaTimingFunction(name: name)
    var points: [Point] = []
    for index in 1 ... 2 {
      var values: [Float] = [0, 0]
      function.getControlPoint(at: index, values: &values)
      points.append(Point(x: Double(values[0]), y: Double(values[1])))
    }

    #expect(abs(curve.first.x - points[0].x) < 0.000001)
    #expect(abs(curve.first.y - points[0].y) < 0.000001)
    #expect(abs(curve.second.x - points[1].x) < 0.000001)
    #expect(abs(curve.second.y - points[1].y) < 0.000001)
  }
}
