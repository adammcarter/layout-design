import CoreGraphics
import Testing
@testable import AppUI

/// Where the selection bar sits: centred at the bottom of the window, its bottom level with the
/// zoom pill's, pushed right to keep 12 points from the pill, and never past the window's 8
/// point margin.
struct SelectionBarPositionTests {
  /// The zoom pill, 104 by 32, 20 points in from the bottom-left corner of a 600 point tall
  /// window.
  private static let pill = CGRect(x: 20, y: 548, width: 104, height: 32)

  /// A bar 212 by 36.
  private static let bar = CGSize(width: 212, height: 36)

  private static func frame(width: CGFloat) -> CGRect {
    SelectionBarPosition.frame(in: CGSize(width: width, height: 600), pill: pill, bar: bar)
  }

  @Test(arguments: [CGFloat(800.0), 1440, 484])
  func `in a wide window the bar is centred, its bottom level with the pill's`(width: CGFloat) {
    let frame = Self.frame(width: width)

    #expect(frame == CGRect(x: (width - 212) / 2, y: 544, width: 212, height: 36))
    #expect(frame.maxY == Self.pill.maxY)
  }

  @Test(arguments: [CGFloat(483.0), 400, 360])
  func `in a narrow window the bar moves right to keep 12 points from the pill`(width: CGFloat) {
    let frame = Self.frame(width: width)

    #expect(frame.minX == Self.pill.maxX + 12)
    #expect(frame.size == Self.bar)
    #expect(frame.maxY == Self.pill.maxY)
  }

  @Test(arguments: [CGFloat(355.0), 300, 230])
  func `a window too narrow for both keeps the bar 8 points inside its right edge`(
    width: CGFloat,
  ) {
    let frame = Self.frame(width: width)

    #expect(frame.maxX == width - 8)
  }

  @Test(arguments: [CGFloat(228.0), 100])
  func `a bar wider than the window less its margins starts 8 points in`(width: CGFloat) {
    #expect(Self.frame(width: width).minX == 8)
  }

  @Test
  func `the bar's bottom follows the pill's`() {
    let pill = CGRect(x: 20, y: 500, width: 104, height: 40)

    let frame = SelectionBarPosition.frame(
      in: CGSize(width: 800, height: 600),
      pill: pill,
      bar: Self.bar,
    )

    #expect(frame.maxY == 540)
  }
}
