import CoreGraphics
import DiagramPictures
import QuickLookThumbnailing

/// Finder's icon of a `.diagram` file: the whole diagram fitted inside the size Finder asks for.
/// A file that cannot be read gives an error, and Finder shows the type's own icon.
final class ThumbnailProvider: QLThumbnailProvider {
  override func provideThumbnail(
    for request: QLFileThumbnailRequest,
    _ handler: @escaping (QLThumbnailReply?, (any Error)?) -> Void,
  ) {
    let pixels = CGSize(
      width: request.maximumSize.width * request.scale,
      height: request.maximumSize.height * request.scale,
    )
    let image: CGImage
    do {
      image = try DiagramFilePicturer().image(
        ofFileAt: request.fileURL,
        fitting: pixels,
        finest: .infinity,
      )
    } catch {
      handler(nil, error)
      return
    }

    let size = CGSize(
      width: Double(image.width) / request.scale,
      height: Double(image.height) / request.scale,
    )
    handler(QLThumbnailReply(contextSize: size) { context in
      // Finder hands over a context in pixels with no scale applied, so draw into the whole
      // area the context offers rather than a rect measured in points.
      context.draw(image, in: context.boundingBoxOfClipPath)
      return true
    }, nil)
  }
}
