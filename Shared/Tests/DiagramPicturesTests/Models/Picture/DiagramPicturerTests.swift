import CoreDiagram
import CoreGraphics
import Testing
@testable import DiagramPictures

struct DiagramPicturerTests {
  private let picturer = DiagramPicturer()

  @Test
  func `a small diagram fits at two pixels a point inside a roomy size`() throws {
    let diagram = try PictureSample.boxes(3)
    let points = try #require(picturer.pointSize(of: diagram))

    let image = try #require(picturer.image(
      of: diagram,
      fitting: CGSize(width: 4000, height: 4000),
      finest: 2,
    ))

    #expect(image.width == Int((points.width * 2).rounded(.up)))
    #expect(image.height == Int((points.height * 2).rounded(.up)))
    #expect(try ImageColors.pixelsUnlikeTheCorner(of: image) > 0)
  }

  @Test
  func `an empty diagram makes a small blank picture`() throws {
    let image = try #require(picturer.image(
      of: PictureSample.empty,
      fitting: CGSize(width: 1000, height: 1000),
      finest: 2,
    ))

    #expect(image.width == 160)
    #expect(image.height == 160)
    #expect(try ImageColors.pixelsUnlikeTheCorner(of: image) == 0)
  }

  @Test(arguments: [
    CGSize(width: 256, height: 256),
    CGSize(width: 1024, height: 768),
    CGSize(width: 37, height: 512),
  ])
  func `a 200-box diagram is scaled down to fit the size, filling one side`(size: CGSize) throws {
    let diagram = try PictureSample.boxes(200)

    let image = try #require(picturer.image(of: diagram, fitting: size, finest: 2))

    #expect(image.width <= Int(size.width))
    #expect(image.height <= Int(size.height))
    #expect(image.width >= Int(size.width) - 1 || image.height >= Int(size.height) - 1)
    #expect(try ImageColors.pixelsUnlikeTheCorner(of: image) > 0)
  }

  @Test
  func `a small diagram is drawn larger to fill a size when no finest scale is set`() throws {
    let diagram = try PictureSample.boxes(1)

    let image = try #require(picturer.image(
      of: diagram,
      fitting: CGSize(width: 1024, height: 1024),
      finest: .infinity,
    ))

    #expect(max(image.width, image.height) >= 1023)
    #expect(max(image.width, image.height) <= 1024)
  }

  @Test(arguments: [
    CGSize(width: 0, height: 100),
    CGSize(width: 100, height: -1),
    CGSize(width: CGFloat.nan, height: 100),
  ])
  func `a size with no room makes no picture`(size: CGSize) throws {
    #expect(try picturer.image(of: PictureSample.boxes(1), fitting: size, finest: 2) == nil)
  }

  @Test
  func `a PNG at a scale has the pixels that scale gives`() throws {
    let diagram = try PictureSample.boxes(2)
    let points = try #require(picturer.pointSize(of: diagram))

    let picture = try #require(picturer.png(of: diagram, scale: 1))

    #expect(picture.width == Int(points.width.rounded(.up)))
    #expect(picture.height == Int(points.height.rounded(.up)))
    #expect(!picture.png.isEmpty)
  }
}
