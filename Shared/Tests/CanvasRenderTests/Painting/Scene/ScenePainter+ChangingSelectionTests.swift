import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// An arrow a change altered cross-fades in the colour its selection in the scene after gives it:
/// the drawing from the scene before takes that selection too, so selecting or deselecting it
/// never shows as a change of colour mid-way.
struct ScenePainterChangingSelectionTests {
  private static let blue = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)

  private static func painted(_ body: (CGContext) throws -> Void) throws -> Bitmap {
    var bitmap = Bitmap(width: 140, height: 80)
    try bitmap.drawFlipped { context in
      try body(context)
    }
    return bitmap
  }

  @Test(arguments: [0.0, 0.5])
  func `an arrow selected in the scene after cross-fades in its selected colour throughout`(
    progress: Double,
  ) throws {
    let line = try SceneSample.connector(
      points: [Point(x: 5, y: 30), Point(x: 130, y: 30)],
      line: SceneSample.line(width: 4),
    )
    var selected = line
    selected.isSelected = true
    let before = SceneSample.scene([], connectors: [line])
    let after = SceneSample.scene([], connectors: [selected])
    let painter = ScenePainter(appearance: .light, accent: Self.blue)
    let plain = try Self.painted { context in
      painter.paint(after, in: context)
    }
    let unselected = try Self.painted { context in
      painter.paint(before, in: context)
    }

    let changing = try ChangingLooks(
      before: before,
      progress: [ItemIdentifier(validating: "c"): progress],
    )

    let mid = try Self.painted { context in
      painter.paint(after, in: context, changing: changing)
    }

    let shown = mid.pixel(x: 60, y: 30)
    let expected = plain.pixel(x: 60, y: 30)
    #expect(expected != unselected.pixel(x: 60, y: 30))
    #expect(abs(shown.red - expected.red) <= 2, "\(shown)")
    #expect(abs(shown.green - expected.green) <= 2, "\(shown)")
    #expect(abs(shown.blue - expected.blue) <= 2, "\(shown)")
    #expect(shown.alpha == 255)
  }
}
