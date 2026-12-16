import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

struct ScenePainterNoteTests {
  private static let red = Pixel(red: 255, green: 0, blue: 0, alpha: 255)
  private static let paper = Pixel(red: 255, green: 242, blue: 179, alpha: 255)
  private static let pin = Pixel(red: 199, green: 158, blue: 26, alpha: 255)

  private static func painted(
    _ notes: [SceneNote],
    over shapes: [SceneShape] = [],
    connectors: [SceneConnector] = [],
  ) throws -> Bitmap {
    var bitmap = Bitmap(width: 100, height: 60)
    try bitmap.drawFlipped { context in
      ScenePainter(appearance: .light).paint(
        SceneSample.scene(shapes, connectors: connectors, notes: notes),
        in: context,
      )
    }
    return bitmap
  }

  @Test
  func `a note's card is painted in the paper colour over shapes and labels`() throws {
    let box = try SceneSample.shape(frame: Rect(x: 0, y: 0, width: 100, height: 60))
    let labelled = try SceneSample.connector(
      points: [Point(x: 10, y: 30), Point(x: 90, y: 30)],
      line: SceneSample.line(width: 2),
      label: SceneLabel(
        frame: Rect(x: 30, y: 20, width: 40, height: 20),
        cornerRadius: 10,
        texts: [],
      ),
    )

    let bitmap = try Self.painted(
      [SceneSample.note(frame: Rect(x: 20, y: 10, width: 60, height: 40))],
      over: [box],
      connectors: [labelled],
    )

    #expect(bitmap.pixel(x: 50, y: 30).isClose(to: Self.paper))
    #expect(bitmap.pixel(x: 25, y: 45).isClose(to: Self.paper))
    #expect(bitmap.pixel(x: 5, y: 5) == Self.red)
  }

  @Test
  func `a note's text is painted on its card`() throws {
    let text = SceneText(
      text: "note",
      role: .note,
      frame: Rect(x: 20, y: 20, width: 60, height: 15),
      isCentered: false,
      isStruckThrough: false,
    )

    let bitmap = try Self.painted([
      SceneSample.note(frame: Rect(x: 10, y: 10, width: 80, height: 40), texts: [text]),
    ])

    let inked = (20 ..< 50).flatMap { column in
      (20 ..< 35).map { row in
        bitmap.pixel(x: column, y: row)
      }
    }.filter { pixel in
      !pixel.isClose(to: Self.paper, allowance: 40)
    }

    #expect(inked.count > 10)
    #expect(bitmap.pixel(x: 70, y: 45).isClose(to: Self.paper))
  }

  @Test
  func `a pin is a dashed line ending in a dot on the item`() throws {
    let bitmap = try Self.painted([
      SceneSample.note(
        frame: Rect(x: 0, y: 0, width: 6, height: 6),
        pin: ScenePin(start: Point(x: 10, y: 30), end: Point(x: 80, y: 30)),
      ),
    ])

    let alphas = (14 ..< 70).map { column in
      bitmap.pixel(x: column, y: 30).alpha
    }

    #expect(bitmap.pixel(x: 80, y: 30).isClose(to: Self.pin))
    #expect(bitmap.pixel(x: 80, y: 28).isClose(to: Self.pin))
    #expect(bitmap.pixel(x: 80, y: 22).alpha == 0)
    #expect(alphas.contains { $0 > 100 })
    #expect(alphas.contains(0))
  }

  @Test(arguments: [true, false])
  func `a pin passes behind every card, whichever note comes first`(isPinnedFirst: Bool) throws {
    let pinned = try SceneSample.note(
      frame: Rect(x: 0, y: 0, width: 6, height: 6),
      pin: ScenePin(start: Point(x: 10, y: 30), end: Point(x: 90, y: 30)),
    )
    let card = try SceneSample.note(frame: Rect(x: 40, y: 20, width: 20, height: 20))

    let bitmap = try Self.painted(isPinnedFirst ? [pinned, card] : [card, pinned])

    let crossed = (42 ..< 58).map { column in
      bitmap.pixel(x: column, y: 30)
    }

    let isCovered = crossed.allSatisfy { pixel in
      pixel.isClose(to: Self.paper)
    }

    #expect(isCovered)
  }

  @Test
  func `a note with no pin paints only its card`() throws {
    let bitmap = try Self.painted([
      SceneSample.note(frame: Rect(x: 0, y: 0, width: 6, height: 6)),
    ])

    #expect(bitmap.pixel(x: 80, y: 30).alpha == 0)
    #expect(bitmap.pixel(x: 3, y: 3).isClose(to: Self.paper))
  }

  @Test
  func `a card casts a soft shadow, stronger below it than above`() throws {
    let bitmap = try Self.painted([
      SceneSample.note(frame: Rect(x: 20, y: 15, width: 60, height: 25)),
    ])

    let below = bitmap.pixel(x: 50, y: 41).alpha
    let above = bitmap.pixel(x: 50, y: 13).alpha

    #expect(below > 0)
    #expect(below < 255)
    #expect(below > above)
    #expect(bitmap.pixel(x: 50, y: 55).alpha == 0)
  }
}
