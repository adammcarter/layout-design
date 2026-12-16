import CoreGeometry
import Testing

struct LinkLinesTests {
  private static func box(
    _ x: Double,
    _ y: Double,
  ) -> Rect {
    Rect(x: x, y: y, width: 100, height: 40)
  }

  @Test(
    arguments: [
      (0.0, 100.0, 1),
      (49.0, 100.0, 1),
      (50.0, 100.0, 0),
      (-49.0, 100.0, 1),
      (-50.0, 100.0, 0),
      (300.0, 100.0, 0),
      (0.0, 300.0, 0),
      (0.0, -100.0, 0),
    ],
  )
  func `a link whose line runs through the inside of another box is counted`(
    x: Double,
    y: Double,
    through: Int,
  ) {
    // The link runs straight down from the first box to the second; the third is the one moved.
    let frames = [Self.box(0, 0), Self.box(0, 200), Self.box(x, y)]
    let links = [SampleLink(from: 0, to: 1, label: .zero)]

    #expect(LinkLines.throughBoxes(frames: frames, links: links) == through)
  }

  @Test
  func `a slanted line through a box's corner region is counted, and one that clears it is not`() {
    let frames = [Self.box(0, 0), Self.box(400, 200), Self.box(150, 80), Self.box(150, 200)]
    let links = [SampleLink(from: 0, to: 1, label: .zero)]

    #expect(LinkLines.throughBoxes(frames: Array(frames.prefix(3)), links: links) == 1)
    #expect(LinkLines.throughBoxes(frames: [frames[0], frames[1], frames[3]], links: links) == 0)
  }

  @Test
  func `a link's own two boxes, and a link from a box to itself, never count`() {
    let frames = [Self.box(0, 0), Self.box(0, 200), Self.box(0, 100)]
    let links = [
      SampleLink(from: 0, to: 2, label: .zero),
      SampleLink(from: 2, to: 1, label: .zero),
      SampleLink(from: 2, to: 2, label: .zero),
    ]

    #expect(LinkLines.throughBoxes(frames: frames, links: links) == 0)
  }

  @Test
  func `each link is counted once however many boxes it runs through`() {
    let frames = [Self.box(0, 0), Self.box(0, 300), Self.box(0, 100), Self.box(0, 200)]
    let links = [SampleLink(from: 0, to: 1, label: .zero)]

    #expect(LinkLines.throughBoxes(frames: frames, links: links) == 1)
  }
}
