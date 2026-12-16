import CanvasRender
import CoreDiagram
import SwiftUI

/// Lets File ▸ Export as PNG… reach a document window: it shows the system's save panel for the
/// window's picture when the command is chosen. The picture is the window's diagram as it shows
/// it now, in the window's appearance, with its figures' pictures; nothing about it is saved in
/// the document or goes on the undo stack.
struct PictureExporting: ViewModifier {
  let live: LiveDiagram

  /// The window's figures' pictures, as its canvas shows them.
  let pictures: [ItemIdentifier: FigurePicture]

  /// The window's file; none for a document never saved, whose picture is "Untitled".
  let fileURL: URL?

  @Environment(\.colorScheme)
  private var colorScheme

  @State
  private var exporter = PictureExporter()

  func body(content: Content) -> some View {
    let picture = picture
    content
      .fileExporter(
        isPresented: $exporter.isShowing,
        item: picture,
        contentTypes: [.png],
        defaultFilename: picture?.fileName,
      ) { _ in
        // The system's panel reports a failure itself.
      } onCancellation: {
        // Nothing was saved.
      }
      .focusedSceneValue(exporter)
  }

  /// The window's picture, none when its diagram has nothing in it.
  private var picture: DiagramPNG? {
    guard PictureExport.hasContent(live.diagram) else {
      return nil
    }

    return DiagramPNG(
      fileName: PictureExport.fileName(forDocumentNamed: fileURL?.lastPathComponent),
      source: DiagramPNGSource(
        scene: live.baseScene,
        appearance: colorScheme == .dark ? .dark : .light,
        pictures: pictures,
      ),
    )
  }
}

extension View {
  /// Lets the File menu's picture command reach this window (`PictureExporting`).
  func pictureExporting(
    live: LiveDiagram,
    pictures: [ItemIdentifier: FigurePicture],
    fileURL: URL?,
  ) -> some View {
    modifier(PictureExporting(live: live, pictures: pictures, fileURL: fileURL))
  }
}
