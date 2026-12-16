import CoreDiagram
import CoreGeometry
import Testing
@testable import AgentMCP

struct MermaidBlockSizeTests {
  @Test(arguments: [
    (300.0, 200.0, 300.0, 200.0),
    (2000.0, 2000.0, 2000.0, 2000.0),
    (40.0, 40.0, 40.0, 40.0),
    (4000.0, 1000.0, 2000.0, 500.0),
    (1000.0, 4000.0, 500.0, 2000.0),
    (5000.0, 2500.0, 2000.0, 1000.0),
    (10.0, 300.0, 40.0, 300.0),
    (300.0, 10.0, 300.0, 40.0),
    (10.0, 10.0, 40.0, 40.0),
    (4000.0, 20.0, 2000.0, 40.0),
  ])
  func `a picture's size is scaled down evenly to fit, then each short side raised to the least`(
    width: Double,
    height: Double,
    savedWidth: Double,
    savedHeight: Double,
  ) {
    let size = MermaidBlockSize.size(width: width, height: height)

    #expect(size == Size(width: savedWidth, height: savedHeight))
  }

  @Test(arguments: [
    (2000.0000001, 3.0),
    (6000.0, 6000.0001),
    (1e9, 1e-9),
    (0.0, 0.0),
    (-5.0, 50.0),
    (Double.nan, 100.0),
    (Double.infinity, 100.0),
  ])
  func `every size it gives is one a diagram keeps`(
    width: Double,
    height: Double,
  ) {
    let size = MermaidBlockSize.size(width: width, height: height)

    for side in [size.width, size.height] {
      #expect(side >= Diagram.minimumShapeSide, "\(width) by \(height) gave \(size)")
      #expect(side <= Diagram.maximumShapeSide, "\(width) by \(height) gave \(size)")
    }
  }
}
