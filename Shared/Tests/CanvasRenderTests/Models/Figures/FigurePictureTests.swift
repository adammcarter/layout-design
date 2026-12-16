import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Foundation
import Testing

/// A figure's picture: equal when made from the same bytes or message, and bytes that hold no
/// PDF page draw nothing.
struct FigurePictureTests {
  @Test
  func `two pictures drawn from the same bytes are equal, and from other bytes are not`() throws {
    let red = try FigurePDF.solid(width: 80, height: 40)
    let wide = try FigurePDF.solid(width: 120, height: 40)

    #expect(FigurePicture.drawn(red) == FigurePicture.drawn(red))
    #expect(FigurePicture.drawn(red) != FigurePicture.drawn(wide))
  }

  @Test
  func `failed pictures are equal by their message, and pending ones are all equal`() {
    #expect(FigurePicture.failed("a") == FigurePicture.failed("a"))
    #expect(FigurePicture.failed("a") != FigurePicture.failed("b"))
    #expect(FigurePicture.pending == FigurePicture.pending)
    #expect(FigurePicture.pending != FigurePicture.failed(""))
  }

  @Test
  func `bytes that hold no PDF page leave the picture area empty`() throws {
    let figure = try SceneFigure(
      id: ItemIdentifier(validating: "f"),
      frame: Rect(x: 0, y: 0, width: 60, height: 60),
      pictureFrame: Rect(x: 10, y: 10, width: 40, height: 40),
      title: nil,
    )
    let painter = ScenePainter(appearance: .light)
    var bitmap = Bitmap(width: 60, height: 60)

    try bitmap.drawFlipped { context in
      painter.paint(
        DiagramScene(
          shapes: [],
          connectors: [],
          notes: [],
          figures: [figure],
          bounds: figure.frame,
        ),
        in: context,
        pictures: [figure.id: .drawn(Data("not a pdf".utf8))],
      )
    }

    let card = Pixel(painter.canvasColor)
    let area = (10 ..< 50).flatMap { y in
      (10 ..< 50).map { x in
        bitmap.pixel(x: x, y: y)
      }
    }
    let isEmpty = area.allSatisfy { pixel in
      pixel.isClose(to: card)
    }
    #expect(isEmpty)
  }
}
