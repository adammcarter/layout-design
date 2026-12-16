import DiagramPictures
import QuickLookUI
import UniformTypeIdentifiers

/// The space-bar preview of a `.diagram` file: a PNG of the whole diagram, drawn as the app lays
/// it out. A file that cannot be read throws, and Quick Look shows its own fallback.
final class PreviewProvider: QLPreviewProvider, QLPreviewingController {
  /// The largest picture, in pixels a side, and the most pixels to a point.
  private static let largest = CGSize(width: 4096, height: 4096)
  private static let finest = 2.0

  func providePreview(for request: QLFilePreviewRequest) async throws -> QLPreviewReply {
    let picture = try DiagramFilePicturer().png(
      ofFileAt: request.fileURL,
      fitting: Self.largest,
      finest: Self.finest,
    )
    let size = CGSize(
      width: Double(picture.width) / Self.finest,
      height: Double(picture.height) / Self.finest,
    )
    let png = picture.png
    return QLPreviewReply(dataOfContentType: .png, contentSize: size) { _ in
      png
    }
  }
}
