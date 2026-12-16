import CoreDiagram
import CoreGraphics
import DiagramFiles
import Foundation
import Testing
@testable import DiagramPictures

struct DiagramFilePicturerTests {
  private let picturer = DiagramFilePicturer()

  @Test
  func `a saved diagram's file makes a picture that fits the size`() throws {
    let url = try PictureSample.file(of: PictureSample.boxes(5))

    let image = try picturer.image(
      ofFileAt: url,
      fitting: CGSize(width: 300, height: 200),
      finest: 2,
    )

    #expect(image.width <= 300)
    #expect(image.height <= 200)
    #expect(try ImageColors.pixelsUnlikeTheCorner(of: image) > 0)
  }

  @Test
  func `a saved diagram's file makes a PNG of its size in pixels`() throws {
    let url = try PictureSample.file(of: PictureSample.boxes(200))

    let picture = try picturer.png(
      ofFileAt: url,
      fitting: CGSize(width: 2048, height: 2048),
      finest: 2,
    )

    #expect(picture.width <= 2048)
    #expect(picture.height <= 2048)
    #expect(max(picture.width, picture.height) >= 2047)
    #expect(!picture.png.isEmpty)
  }

  @Test
  func `an empty diagram's file makes a picture`() throws {
    let url = try PictureSample.file(of: PictureSample.empty)

    let image = try picturer.image(
      ofFileAt: url,
      fitting: CGSize(width: 512, height: 512),
      finest: 2,
    )

    #expect(image.width == 160)
  }

  @Test
  func `a file that is not a diagram is refused with the reason`() throws {
    let url = try PictureSample.file(holding: Data("not a diagram".utf8))

    #expect(throws: DiagramFilePictureError.unreadable(.notADiagramFile)) {
      try picturer.image(ofFileAt: url, fitting: CGSize(width: 512, height: 512), finest: 2)
    }
  }

  @Test
  func `a missing file is refused as unreadable`() throws {
    let url = try PictureSample.file(holding: Data()).deletingLastPathComponent()
      .appending(path: "gone.diagram")

    do {
      _ = try picturer.png(ofFileAt: url, fitting: CGSize(width: 512, height: 512), finest: 2)
      Issue.record("a missing file made a picture")
    } catch let .unreadable(.cannotRead(reason)) {
      #expect(!reason.isEmpty)
    } catch {
      Issue.record("refused as \(error), not unreadable")
    }
  }

  @Test
  func `a size with no room is refused as not drawn`() throws {
    let url = try PictureSample.file(of: PictureSample.boxes(1))

    #expect(throws: DiagramFilePictureError.notDrawn) {
      try picturer.image(ofFileAt: url, fitting: CGSize(width: 0, height: 0), finest: 2)
    }
  }

  @Test
  func `every block's card shows the placeholder, never a drawing`() throws {
    let diagram = try PictureSample.withMermaid()

    let pictures = DiagramFilePicturer.placeholders(for: diagram)

    #expect(pictures == [
      diagram.figures[0].id: .failed(DiagramFilePicturer.placeholderSentence),
    ])
  }

  @Test
  func `a file holding a Mermaid block makes a picture without drawing Mermaid`() throws {
    let url = try PictureSample.file(of: PictureSample.withMermaid())

    let image = try picturer.image(
      ofFileAt: url,
      fitting: CGSize(width: 512, height: 512),
      finest: 2,
    )

    #expect(try ImageColors.pixelsUnlikeTheCorner(of: image) > 0)
  }
}
