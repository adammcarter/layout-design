import CanvasRender
import Testing
@testable import AgentMCP

/// The scale a picture is drawn at, chosen from its size in points so it is never more than
/// 2000 pixels on a side.
struct PictureScaleTests {
  /// The scale chosen, or nil when the picture is refused or the size is not a size.
  private static func scale(
    _ width: Double,
    _ height: Double,
  ) -> Double? {
    if case let .drawn(scale) = PictureScale.choose(width: width, height: height) {
      return scale
    }
    return nil
  }

  @Test
  func `the limits are 2000 pixels, two pixels to a point, and half a pixel at least`() {
    #expect(PictureScale.longestSide == 2000)
    #expect(PictureScale.finest == 2)
    #expect(PictureScale.coarsest == 0.5)
  }

  @Test(arguments: [(300.0, 200.0), (1000, 1000), (1000, 10), (10, 1000), (80, 80)])
  func `a picture that fits at two pixels to a point is drawn at two`(
    width: Double,
    height: Double,
  ) {
    #expect(PictureScale.choose(width: width, height: height) == .drawn(2))
  }

  @Test(arguments: [
    (1001.0, 500.0), (80, 3636.37), (3000, 100), (1000.2, 1000.2), (2802, 1760), (481, 3636),
  ])
  func `a larger picture is drawn so its longer side is exactly 2000 pixels`(
    width: Double,
    height: Double,
  ) throws {
    let scale = try #require(Self.scale(width, height))

    let long = ScenePicture.pixelCount(ofPoints: max(width, height), scale: scale)
    let short = ScenePicture.pixelCount(ofPoints: min(width, height), scale: scale)
    #expect(scale < 2)
    #expect(scale >= 0.5)
    #expect(long == 2000)
    #expect(short <= 2000)
  }

  @Test
  func `a side of 1001 points is drawn just under two pixels to a point`() throws {
    let scale = try #require(Self.scale(1001, 10))

    #expect(scale < 2)
    #expect(scale > 1.99)
    #expect(ScenePicture.pixelCount(ofPoints: 1001, scale: scale) == 2000)
  }

  @Test
  func `every longer side from 1000 to 4000 points comes out exactly 2000 pixels`() throws {
    var long = 1000.01
    while long <= 4000 {
      let scale = try #require(Self.scale(long, long / 3))

      #expect(ScenePicture.pixelCount(ofPoints: long, scale: scale) == 2000, "\(long)")
      #expect(ScenePicture.pixelCount(ofPoints: long / 3, scale: scale) <= 2000, "\(long)")
      long += 0.73
    }
  }

  @Test(arguments: [(4000.0, 10.0), (10, 4000)])
  func `a picture 4000 points long is drawn at half a pixel to a point`(
    width: Double,
    height: Double,
  ) {
    #expect(PictureScale.choose(width: width, height: height) == .drawn(0.5))
  }

  @Test(arguments: [(4000.01, 10.0), (10, 4001), (9000, 9000)])
  func `a picture longer than 4000 points is too large`(
    width: Double,
    height: Double,
  ) {
    #expect(PictureScale.choose(width: width, height: height) == .tooLarge)
  }

  @Test(arguments: [
    (0.0, 10.0), (10, 0), (0, 0), (-5, 10), (10, -5), (.nan, 10), (10, .infinity),
  ])
  func `a size that is not a positive width and height has no scale`(
    width: Double,
    height: Double,
  ) {
    #expect(PictureScale.choose(width: width, height: height) == nil)
  }
}
