import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// A change that removes a box and adds another in its place plays both at once: the old one
/// shrinks as it fades out over 0.2 s, from the scene before, over the new one growing in as it
/// fades in over 0.25 s. Part way both show; where both cover a pixel the fill never thins to
/// the canvas, only a little: what of the canvas shows through is what both leave of it, the
/// product of the two transparencies, at most about 15% (at 0.1 s: 0.315 × 0.45).
struct ScenePainterReplacingTests {
  private typealias Sample = MotionSample

  /// A diagram of one opaque red box under the name, where every version of it stands.
  private static func diagram(_ name: String) throws -> Diagram {
    var box = try Sample.box(name, at: Point(x: 0, y: 0), title: "")
    box.fill = DiagramColor(red: 1, green: 0, blue: 0, opacity: 1)
    return try Diagram(title: "One", direction: .down, shapes: [box], connectors: [], notes: [])
  }

  @Test(arguments: [0, 0.05, 0.1, 0.15, 0.19, 0.2, 0.24, 0.25])
  func `a box taking a removed box's place shows with it part way, and never flashes`(
    seconds: Double,
  ) throws {
    let old = try Self.diagram("old")
    let new = try Self.diagram("new")
    let before = Sample.scene(old)
    let after = Sample.scene(new)
    let looks = Sample.motion(from: old, to: new).looks(at: seconds)
    let area = CanvasArea.rect(around: after)
    var bitmap = Bitmap(width: Int(area.width), height: Int(area.height))
    try bitmap.drawFlipped { context in
      let painter = ScenePainter(appearance: .light)
      painter.paintCanvas(after, in: context, looks: looks.arriving)
      context.translateBy(x: -area.minX, y: -area.minY)
      painter.paintLeaving(before, in: context, looks: looks.leaving)
    }

    let leaving = try #require(looks.leaving[Sample.identifier("old")])
    let arriving = try #require(looks.arriving[Sample.identifier("new")])
    if seconds > 0, seconds < 0.2 {
      #expect(leaving.opacity > 0, "\(leaving)")
      #expect(arriving.opacity > 0, "\(arriving)")
    }
    let box = try #require(after.shapes.first)
    let middle = CanvasArea.viewRect(of: box.frame, in: after)
    let pixel = bitmap.pixel(x: Int(middle.midX), y: Int(middle.midY))
    let canvas = bitmap.pixel(x: 0, y: 0)
    // Red over the canvas: how far the green has dropped from the canvas's is the red's cover.
    let cover = Double(canvas.green - pixel.green) / Double(canvas.green)
    #expect(cover > 0.85, "\(pixel) over \(canvas)")
  }
}
