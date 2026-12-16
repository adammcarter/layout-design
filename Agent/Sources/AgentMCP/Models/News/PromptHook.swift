import CoreDiagram
import DiagramFiles
import Foundation

/// The prompt hook's work: tells, as context for the agent's next prompt, what the person
/// changed in every diagram this reader has seen, then marks each one seen.
///
/// It must finish fast, so each file is read with a short deadline; when an app holding the
/// file does not answer in time, the file is read as it is on disk instead.
public struct PromptHook {
  /// How long a coordinated read may wait for an app holding the file.
  static let deadline = Duration.seconds(1)

  private let seen: any SeenDiagramStoring
  private let files: any DiagramFileReading

  /// Creates the hook for the reader, with its seen copies in the state folder.
  ///
  /// - Parameter reader: The reader's id, the same for the session's server, hook and watcher.
  public init(reader: String) {
    self.init(
      seen: SeenDiagramFolder(
        reader: reader,
        root: SeenDiagramFolder.root(variables: ProcessInfo.processInfo.environment),
      ),
      files: CoordinatedDiagramFile(deadline: Self.deadline),
    )
  }

  init(
    seen: any SeenDiagramStoring,
    files: any DiagramFileReading,
  ) {
    self.seen = seen
    self.files = files
  }

  /// Writes one block for each diagram the person changed, then marks it seen; writes
  /// nothing when nothing changed. A diagram that cannot be read is left for later.
  ///
  /// - Parameter write: Takes each block of text.
  public func run(write: (String) -> Void) {
    for file in seen.seenFiles() {
      guard let now = read(file),
            let news = DiagramNews(file: file, now: now, seen: seen)
      else {
        continue
      }

      write("""
      The person changed \(news.name) since you last looked:
      \(ChangeSummary.text(news.lines))
      \(DiagramNews.advice)
      """)
      news.markTold(in: seen)
    }
  }

  private func read(_ file: URL) -> Diagram? {
    do throws(DiagramFileAccessError) {
      return try files.readDiagram(at: file)
    } catch .timedOut {
      return try? DiagramFile.read(contentsOf: file)
    } catch {
      return nil
    }
  }
}
