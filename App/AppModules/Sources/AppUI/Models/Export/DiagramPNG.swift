import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreTransferable
import Foundation
import UniformTypeIdentifiers

/// A window's diagram as a PNG, to save, named for its document. It is handed over as data, so
/// no file of the app's own is written for it, and drawn only when the save panel asks for it.
struct DiagramPNG: Transferable, Sendable {
  /// The file name the picture is offered under, with its `.png` extension.
  let fileName: String

  /// What the picture is drawn from.
  let source: DiagramPNGSource

  static var transferRepresentation: some TransferRepresentation {
    DataRepresentation(exportedContentType: .png) { picture in
      try await picture.source.png()
    }
    .suggestedFileName { picture in
      picture.fileName
    }
  }
}

/// What a window's picture is drawn from, as the window shows it now: its scene, its
/// appearance and its figures' pictures.
@MainActor
final class DiagramPNGSource {
  private let scene: DiagramScene
  private let appearance: CanvasAppearance
  private let pictures: [ItemIdentifier: FigurePicture]

  init(
    scene: DiagramScene,
    appearance: CanvasAppearance,
    pictures: [ItemIdentifier: FigurePicture],
  ) {
    self.scene = scene
    self.appearance = appearance
    self.pictures = pictures
  }

  /// The PNG (`PictureExport.png(of:appearance:pictures:)`).
  ///
  /// - Throws: `DiagramPNGError.cannotDraw` when there is no picture to make.
  func png() throws(DiagramPNGError) -> Data {
    guard let png = PictureExport.png(of: scene, appearance: appearance, pictures: pictures) else {
      throw .cannotDraw
    }

    return png
  }
}

/// Why a window's picture could not be handed over.
enum DiagramPNGError: Error {
  /// The diagram has nothing in it, or the picture could not be made.
  case cannotDraw
}
