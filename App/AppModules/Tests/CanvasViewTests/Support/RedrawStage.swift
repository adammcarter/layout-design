import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// Diagrams for the redraw's tests and what the canvas shows, read pixel by pixel: boxes `a`,
/// `b` and `c` over a grid of 21 boxes, renamed together to make 21 listed changes.
@MainActor
enum RedrawStage {
  typealias Stage = ArrivalStage

  /// The places of 21 boxes under `a`, `b` and `c`, named with the stem.
  static func grid(_ stem: String) -> [String: Point] {
    Dictionary(uniqueKeysWithValues: (0 ..< 21).map { index in
      ("\(stem)\(index)", Point(x: Double(index % 6) * 105, y: 260 + Double(index / 6) * 50))
    })
  }

  /// The boxes and the grid of `x` boxes, with the named boxes filled red.
  static func diagram(
    adding added: [String: Point] = grid("x"),
    red: Set<String> = [],
  ) throws -> Diagram {
    let diagram = try Stage.diagram(adding: added)
    let reds = diagram.shapes.filter { shape in
      red.contains(shape.id.rawValue)
    }
    let edits = reds.map { shape in
      var shape = shape
      shape.fill = DiagramColor(red: 1, green: 0, blue: 0, opacity: 1)
      return DiagramEdit.changeShape(shape)
    }
    return try diagram.applying(edits)
  }

  /// The diagram with every `x` box renamed: 21 listed changes, which redraw.
  static func renamed(_ diagram: Diagram) throws -> Diagram {
    let grid = diagram.shapes.filter { shape in
      shape.id.rawValue.hasPrefix("x")
    }
    return try diagram.applying(grid.map { shape in
      var shape = shape
      shape.title += " v2"
      return DiagramEdit.changeShape(shape)
    })
  }

  /// What the canvas shows, as the window would.
  static func picture(of stage: Stage) throws -> NSBitmapImageRep {
    let view = stage.view
    let picture = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
    view.cacheDisplay(in: view.bounds, to: picture)
    return picture
  }

  /// One pixel's components, 0 to 255.
  static func pixel(
    _ picture: NSBitmapImageRep,
    x: Int,
    y: Int,
  ) throws -> [Int] {
    let data = try #require(picture.bitmapData)
    let start = y * picture.bytesPerRow + x * picture.samplesPerPixel
    return (0 ..< picture.samplesPerPixel).map { index in
      Int(data[start + index])
    }
  }

  /// The pixels of the rectangle of the canvas, in the canvas's own points, in which the two
  /// pictures differ by more than the levels allowed, one unless told otherwise; the whole canvas
  /// when no rectangle is given.
  static func differing(
    _ one: NSBitmapImageRep,
    _ other: NSBitmapImageRep,
    in rect: CGRect? = nil,
    by allowance: Int = 1,
    of stage: Stage,
  ) throws -> Int {
    try #require(one.pixelsWide == other.pixelsWide && one.pixelsHigh == other.pixelsHigh)
    try #require(one.bytesPerRow == other.bytesPerRow)
    try #require(one.samplesPerPixel == other.samplesPerPixel)
    let first = try #require(one.bitmapData)
    let second = try #require(other.bitmapData)
    let pixels = pixelRect(rect ?? stage.view.bounds, of: stage, in: one)
    let samples = one.samplesPerPixel
    var count = 0
    for y in Int(pixels.minY) ..< Int(pixels.maxY) {
      let row = y * one.bytesPerRow
      for x in Int(pixels.minX) ..< Int(pixels.maxX) {
        let start = row + x * samples
        for sample in start ..< start + samples
          where abs(Int(first[sample]) - Int(second[sample])) > allowance
        {
          count += 1
          break
        }
      }
    }
    return count
  }

  /// The most any sample of the two pictures differs by, in levels.
  static func largestDifference(
    _ one: NSBitmapImageRep,
    _ other: NSBitmapImageRep,
  ) throws -> Int {
    let first = try #require(one.bitmapData)
    let second = try #require(other.bitmapData)
    let count = min(one.bytesPerRow * one.pixelsHigh, other.bytesPerRow * other.pixelsHigh)
    var largest = 0
    for index in 0 ..< count {
      largest = max(largest, abs(Int(first[index]) - Int(second[index])))
    }
    return largest
  }

  /// The rectangle of the canvas, in its own points, in the picture's pixels, rows from the top,
  /// cut to the picture.
  static func pixelRect(
    _ rect: CGRect,
    of stage: Stage,
    in picture: NSBitmapImageRep,
  ) -> CGRect {
    let view = stage.view
    let scale = Double(picture.pixelsWide) / view.bounds.width
    let top = view.isFlipped ? rect.minY : view.bounds.height - rect.maxY
    let pixels = CGRect(
      x: (rect.minX * scale).rounded(.down),
      y: (top * scale).rounded(.down),
      width: (rect.width * scale).rounded(.up),
      height: (rect.height * scale).rounded(.up),
    )
    return pixels.intersection(CGRect(
      x: 0,
      y: 0,
      width: picture.pixelsWide,
      height: picture.pixelsHigh,
    ))
  }

  /// Where the box is on the canvas, in its own points, as the scene draws it.
  static func onCanvas(
    _ name: String,
    in scene: DiagramScene,
    of stage: Stage,
  ) throws -> CGRect {
    let box = try #require(scene.shapes.first { shape in
      shape.id.rawValue == name
    })
    let drawing = stage.view.drawing
    return drawing.convert(CanvasArea.viewRect(of: box.frame, in: drawing.scene), to: stage.view)
  }

  /// A stage that shows the diagram as the person's own, placed at once, nothing playing.
  static func plain(_ diagram: Diagram) throws -> Stage {
    try Stage(diagram)
  }
}
