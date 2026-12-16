import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// While a change plays, each frame marks for drawing only the areas of the items moving in it,
/// and a drawing paints only the items whose areas touch what it draws: a rename in a drawing of
/// 60 boxes paints a handful of items a frame, not all of them. Drawn only where marked, the
/// canvas is, mid-way and at the end, what painting all of it gives, each sample to within a
/// level.
@MainActor
struct CanvasPartialDrawingTests {
  typealias Stage = ArrivalStage

  /// A copy of what the screen holds of the drawing: painted whole once, then only where the
  /// drawing marks, each mark grown out to whole pixels, as AppKit draws.
  @MainActor
  final class ScreenCopy {
    let view: AtOnceDrawingView
    let scale: Double
    let context: CGContext

    init(
      _ view: AtOnceDrawingView,
      scale: Double,
    ) throws {
      self.view = view
      self.scale = scale
      let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
      context = try #require(CGContext(
        data: nil,
        width: Int(view.bounds.width * scale),
        height: Int(view.bounds.height * scale),
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
      ))
      context.translateBy(x: 0, y: Double(context.height))
      context.scaleBy(x: scale, y: -scale)
      paint(view.bounds)
    }

    /// Paints the view inside the rectangle, grown out to whole pixels.
    func paint(_ rect: CGRect) {
      let pixels = CGRect(
        x: rect.minX * scale,
        y: rect.minY * scale,
        width: rect.width * scale,
        height: rect.height * scale,
      )
      .integral
      let grown = CGRect(
        x: pixels.minX / scale,
        y: pixels.minY / scale,
        width: pixels.width / scale,
        height: pixels.height / scale,
      )
      context.saveGState()
      context.clip(to: grown)
      view.paint(in: context, rects: [grown])
      context.restoreGState()
    }

    /// Whether the view has marked the whole of itself for drawing since the copy was made.
    private(set) var wasWholeMarked = false

    /// Paints what the view has marked since last asked: the whole of it, or its rectangles.
    func catchUp() {
      let marked = view.takeMarked()
      wasWholeMarked = wasWholeMarked || marked.isWhole
      if marked.isWhole {
        paint(view.bounds)
      } else {
        for rect in marked.rects {
          paint(rect)
        }
      }
    }

    /// How many samples of the two copies differ by more than a level.
    func differing(from other: ScreenCopy) -> Int {
      guard let one = context.data, let two = other.context.data else {
        return -1
      }

      let count = min(
        context.bytesPerRow * context.height,
        other.context.bytesPerRow * other.context.height,
      )
      let first = one.assumingMemoryBound(to: UInt8.self)
      let second = two.assumingMemoryBound(to: UInt8.self)
      var differing = 0
      for index in 0 ..< count where abs(Int(first[index]) - Int(second[index])) > 1 {
        differing += 1
      }
      return differing
    }
  }

  /// A stage of the big drawing, the change landed and its glide over.
  static func landed(
    to after: Diagram,
  ) throws -> (Stage, AtOnceDrawingView) {
    let before = try BigDiagram.diagram()
    let stage = try Stage(before)
    let drawing = try #require(stage.view.drawing as? AtOnceDrawingView)
    stage.view.land(from: before, to: after, number: 1)
    stage.glide.end()
    return (stage, drawing)
  }

  @Test
  func `a frame of one rename in 60 boxes paints only the items near the renamed box`(
  ) throws {
    let (stage, drawing) = try Self.landed(to: BigDiagram.diagram(renaming: [0]))
    try #require(stage.view.arrival?.motion.isRedraw == false)
    let copy = try ScreenCopy(drawing, scale: 1)
    stage.arrival.move(to: 0.05)
    _ = drawing.takeMarked()

    stage.arrival.move(to: 0.1)
    let marked = drawing.takeMarked()
    drawing.paint(in: copy.context, rects: marked.rects)
    let near = drawing.lastDrawing.painted
    drawing.paint(in: copy.context, rects: [drawing.bounds])
    let everything = drawing.lastDrawing.painted

    #expect(!marked.isWhole)
    #expect(everything == 226)
    // The renamed box, the two arrows on it (line and label each), and the two boxes at their
    // other ends, which the arrows' areas touch.
    #expect(near == 7)
    stage.close()
  }

  @Test(arguments: [1.0, 2])
  func `drawn only where marked, the canvas is mid-way and at the end what painting all gives`(
    scale: Double,
  ) throws {
    var after = try BigDiagram.diagram(renaming: [0, 15, 59])
    after = try after.applying([
      .move(
        ItemIdentifier(validating: "box33"),
        to: DiagramPosition(point: Point(x: 520, y: 520), isPlacedByPerson: true),
      ),
      .addShape(DiagramShape(
        id: ItemIdentifier(validating: "new"),
        form: .rectangle,
        title: "new",
        subtitle: "",
        detail: "",
        icon: nil,
        fill: nil,
        outline: DiagramStroke(color: nil, width: 1, pattern: .solid),
        cornerRadius: 12,
        badge: nil,
        isCrossedOut: false,
        container: nil,
        position: DiagramPosition(point: Point(x: 0, y: 1100), isPlacedByPerson: true),
        size: Size(width: 100, height: 40),
        presetName: nil,
      )),
    ])
    let (stage, drawing) = try Self.landed(to: after)
    try #require(stage.view.arrival?.motion.isRedraw == false)
    _ = drawing.takeMarked()
    let copy = try ScreenCopy(drawing, scale: scale)

    for seconds in [0.02, 0.06, 0.1, 0.15, 0.2, 0.3, 0.5] {
      stage.arrival.move(to: seconds)
      copy.catchUp()
      #expect(try copy.differing(from: ScreenCopy(drawing, scale: scale)) == 0, "\(seconds)")
    }
    #expect(!copy.wasWholeMarked)
    stage.arrival.end()
    copy.catchUp()

    #expect(drawing.looks.isEmpty)
    #expect(drawing.changing == nil)
    #expect(try copy.differing(from: ScreenCopy(drawing, scale: scale)) == 0)
    stage.close()
  }

  @Test
  func `a redraw playing never marks the drawing beneath it for drawing`() throws {
    let renamed = Set(0 ..< 21)
    let (stage, drawing) = try Self.landed(to: BigDiagram.diagram(renaming: renamed))
    try #require(stage.view.arrival?.motion.isRedraw == true)
    stage.arrival.move(to: 0.01)
    _ = drawing.takeMarked()

    for seconds in [0.05, 0.1, 0.2, 0.3] {
      stage.arrival.move(to: seconds)
    }
    let marked = drawing.takeMarked()

    #expect(!marked.isWhole)
    #expect(marked.rects.isEmpty)
    stage.close()
  }
}
