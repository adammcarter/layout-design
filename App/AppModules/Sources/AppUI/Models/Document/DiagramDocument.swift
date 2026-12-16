import CoreDiagram
import DiagramFiles
import Foundation
import SwiftUI
import Synchronization
import UniformTypeIdentifiers

/// A diagram file as the system's document holds it: the system reads it, writes it, autosaves
/// it, renames, moves, duplicates and reverts it. The document holds the diagram the window
/// last committed and nothing else: no drag under way, no text being typed, no zoom, selection
/// or history. It makes no assumption about the thread it is called on.
public final class DiagramDocument: ReferenceFileDocument {
  /// The diagram file type.
  public static let readableContentTypes: [UTType] = [.layoutDesignDiagram]

  private let committed: Mutex<Diagram>

  /// The diagram as last committed.
  public var diagram: Diagram {
    committed.withLock { held in
      held
    }
  }

  /// A new, untitled diagram: nothing in it, flowing down, with no title.
  public convenience init() {
    self.init(diagram: Diagram(title: "", direction: .down))
  }

  /// What the system's alert says when the file's contents were not handed over.
  static let missingContentsReason = "it changed while it was being read"

  /// Reads the file.
  ///
  /// - Throws: The `DiagramFileError` naming why the file was refused.
  public init(configuration: ReadConfiguration) throws {
    committed = try Mutex(Self.diagram(inContents: configuration.file.regularFileContents))
  }

  init(diagram: Diagram) {
    committed = Mutex(diagram)
  }

  convenience init(data: Data) throws(DiagramFileError) {
    try self.init(diagram: Self.diagram(in: data))
  }

  /// The diagram as last committed, to be written.
  public func snapshot(contentType _: UTType) throws -> Diagram {
    diagram
  }

  /// The file's contents for the snapshot.
  ///
  /// - Throws: The `DiagramFileError` naming why the diagram could not be written.
  public func fileWrapper(
    snapshot: Diagram,
    configuration _: WriteConfiguration,
  ) throws -> FileWrapper {
    try FileWrapper(regularFileWithContents: Self.contents(of: snapshot))
  }

  /// Takes a committed diagram as the one to write.
  func hold(_ newDiagram: Diagram) {
    committed.withLock { held in
      held = newDiagram
    }
  }

  /// The bytes the file holds for a snapshot.
  static func contents(of snapshot: Diagram) throws(DiagramFileError) -> Data {
    try DiagramFile.encode(snapshot)
  }

  /// The diagram in a file's contents as the system hands them over. A file wrapper may hand
  /// over none, as when the file changed after the wrapper was made or the read failed for a
  /// moment: that is a file that could not be read, never one that is not a diagram.
  static func diagram(inContents contents: Data?) throws(DiagramFileError) -> Diagram {
    guard let contents else {
      throw .cannotRead(missingContentsReason)
    }

    return try diagram(in: contents)
  }

  private static func diagram(in data: Data) throws(DiagramFileError) -> Diagram {
    try DiagramFile.decode(data)
  }
}
