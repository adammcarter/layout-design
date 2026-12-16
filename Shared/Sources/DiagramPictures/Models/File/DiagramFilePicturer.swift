import CanvasRender
import CoreDiagram
import CoreGraphics
import DiagramFiles
import Foundation

/// Makes a picture of a `.diagram` file for Quick Look: the whole diagram, fitted to a size,
/// with every figure's card showing a sentence in place of its drawing, since Mermaid needs a
/// web view, which Quick Look's sandbox does not start.
public struct DiagramFilePicturer: Sendable {
  /// What every figure's card shows.
  public static let placeholderSentence = "Open the diagram in Layout Design to see this drawing."

  private let picturer = DiagramPicturer()

  /// A picturer of files.
  public init() {}

  /// The whole diagram in the file, at the largest scale, up to `finest` pixels to a point, at
  /// which it fits inside the size in pixels.
  ///
  /// - Throws: `unreadable` with the reason when the file is not a diagram this version reads,
  ///   and `notDrawn` when the size has no room or the picture cannot be made.
  public func image(
    ofFileAt url: URL,
    fitting size: CGSize,
    finest: Double,
  ) throws(DiagramFilePictureError) -> CGImage {
    let diagram = try Self.diagram(at: url)
    guard
      let image = picturer.image(
        of: diagram,
        fitting: size,
        finest: finest,
        pictures: Self.placeholders(for: diagram),
      )
    else {
      throw .notDrawn
    }

    return image
  }

  /// The same picture as `image(ofFileAt:fitting:finest:)`, as a PNG.
  ///
  /// - Throws: as `image(ofFileAt:fitting:finest:)` does.
  public func png(
    ofFileAt url: URL,
    fitting size: CGSize,
    finest: Double,
  ) throws(DiagramFilePictureError) -> DrawnPicture {
    let diagram = try Self.diagram(at: url)
    guard
      let points = picturer.pointSize(of: diagram),
      let scale = DiagramPicturer.scale(fitting: points, within: size, finest: finest),
      let picture = picturer.png(
        of: diagram,
        scale: scale,
        pictures: Self.placeholders(for: diagram),
      )
    else {
      throw .notDrawn
    }

    return picture
  }

  /// The picture each figure's card shows, by its id: the placeholder sentence.
  public static func placeholders(for diagram: Diagram) -> [ItemIdentifier: FigurePicture] {
    Dictionary(uniqueKeysWithValues: diagram.figures.map { figure in
      (figure.id, FigurePicture.failed(placeholderSentence))
    })
  }

  private static func diagram(at url: URL) throws(DiagramFilePictureError) -> Diagram {
    do {
      return try DiagramFile.read(contentsOf: url)
    } catch {
      throw .unreadable(error)
    }
  }
}
