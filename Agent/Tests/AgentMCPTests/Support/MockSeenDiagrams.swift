import CoreDiagram
import Foundation
import Synchronization
@testable import AgentMCP

/// Keeps seen diagrams in memory, for one reader, as the folder store keeps them on disk.
final class MockSeenDiagrams: SeenDiagramStoring {
  private let entries = Mutex<[URL: SeenDiagram]>([:])
  private let closed = Mutex<Set<URL>>([])

  func seenDiagram(for file: URL) -> SeenDiagram? {
    entries.withLock { entries in
      entries[file]
    }
  }

  func markSeen(
    _ diagram: Diagram,
    in file: URL,
    summary: String?,
  ) {
    entries.withLock { entries in
      let kept = summary ?? entries[file]?.summary
      entries[file] = SeenDiagram(file: file, diagram: diagram, summary: kept)
    }
  }

  func close(_ file: URL) {
    guard seenDiagram(for: file) != nil else {
      return
    }

    closed.withLock { closed in
      _ = closed.insert(file)
    }
  }

  func reopen(_ file: URL) {
    closed.withLock { closed in
      _ = closed.remove(file)
    }
  }

  func isClosed(_ file: URL) -> Bool {
    closed.withLock { closed in
      closed.contains(file)
    }
  }

  func forgetAll() {
    entries.withLock { entries in
      entries = [:]
    }
    closed.withLock { closed in
      closed = []
    }
  }

  func seenFiles() -> [URL] {
    let closedFiles = closed.withLock { closed in
      closed
    }
    return entries.withLock { entries in
      entries.keys.filter { file in
        !closedFiles.contains(file)
      }.sorted { first, second in
        first.path < second.path
      }
    }
  }
}
