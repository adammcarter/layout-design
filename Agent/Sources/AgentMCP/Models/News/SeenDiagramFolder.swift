import CoreDiagram
import DiagramFiles
import Foundation

/// The seen copies of one reader, in a state folder outside every project:
/// `<state>/readers/<reader>/<diagram>-<hash>.diagram`, in the saved-file format, with a
/// `.json` record beside it naming the diagram's file, the last summary told and whether it is
/// closed. The hash is
/// a short, fixed hash of the project's path, the same in every process, so two projects'
/// diagrams of one name stay apart.
struct SeenDiagramFolder: SeenDiagramStoring {
  /// The variable that moves the state folder, for tests.
  static let stateVariable = "CANVAS_STATE_DIR"

  /// The state folder's name in the user's caches folder.
  static let cachesName = "com.adammcarter.layout-design.canvas"

  let folder: URL

  init(
    reader: String,
    root: URL,
  ) {
    folder = root
      .appending(path: "readers", directoryHint: .isDirectory)
      .appending(path: Self.folderName(for: reader), directoryHint: .isDirectory)
  }

  /// The state folder: `CANVAS_STATE_DIR` when it is set, else one in the user's caches
  /// folder.
  static func root(variables: [String: String]) -> URL {
    if let path = variables[stateVariable], !path.isEmpty {
      return URL(fileURLWithPath: path, isDirectory: true)
    }

    let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
      ?? FileManager.default.temporaryDirectory
    return caches.appending(path: cachesName, directoryHint: .isDirectory)
  }

  func seenDiagram(for file: URL) -> SeenDiagram? {
    let key = Self.key(for: file)
    guard let record = record(named: key),
          let data = try? Data(contentsOf: diagramURL(named: key)),
          let diagram = try? DiagramFile.decode(data)
    else {
      return nil
    }

    return SeenDiagram(file: file, diagram: diagram, summary: record.summary)
  }

  func markSeen(
    _ diagram: Diagram,
    in file: URL,
    summary: String?,
  ) {
    let key = Self.key(for: file)
    let kept = record(named: key)
    let record = SeenRecord(
      file: Self.path(of: file),
      summary: summary ?? kept?.summary,
      closed: kept?.closed,
    )
    guard let recordData = try? JSONEncoder().encode(record),
          let diagramData = try? DiagramFile.encode(diagram)
    else {
      return
    }

    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try? recordData.write(to: recordURL(named: key), options: .atomic)
    try? diagramData.write(to: diagramURL(named: key), options: .atomic)
  }

  func close(_ file: URL) {
    setClosed(true, file)
  }

  func reopen(_ file: URL) {
    setClosed(false, file)
  }

  func isClosed(_ file: URL) -> Bool {
    record(named: Self.key(for: file))?.closed == true
  }

  func forgetAll() {
    try? FileManager.default.removeItem(at: folder)
  }

  func seenFiles() -> [URL] {
    let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
    return names.filter { name in
      name.hasSuffix(".json")
    }.compactMap { name -> URL? in
      let key = String(name.dropLast(".json".count))
      guard let record = record(named: key),
            record.closed != true,
            FileManager.default.fileExists(atPath: diagramURL(named: key).path)
      else {
        return nil
      }

      return URL(fileURLWithPath: record.file)
    }.sorted { first, second in
      first.path < second.path
    }
  }

  /// The name a seen copy is kept under: the diagram's name and a short hash of its project.
  static func key(for file: URL) -> String {
    let name = file.deletingPathExtension().lastPathComponent
    let project = file.deletingLastPathComponent().deletingLastPathComponent()
    return "\(name)-\(shortHash(path(of: project)))"
  }

  /// The reader's folder: its id when that is a plain word of letters, digits, hyphens and
  /// underscores, else a short hash of it.
  static func folderName(for reader: String) -> String {
    let isPlain = (1 ... 64).contains(reader.count) && reader.unicodeScalars.allSatisfy { scalar in
      scalar
        .isASCII && (CharacterSet.alphanumerics.contains(scalar) || scalar == "-" || scalar == "_")
    }
    return isPlain ? reader : "reader-\(shortHash(reader))"
  }

  /// The first eight hex digits of the text's FNV-1a hash, which, unlike Swift's own hashing,
  /// is the same in every process.
  private static func shortHash(_ text: String) -> String {
    let hash = text.utf8.reduce(UInt64(14_695_981_039_346_656_037)) { hash, byte in
      (hash ^ UInt64(byte)) &* 1_099_511_628_211
    }
    let digits = String(hash, radix: 16)
    return String((String(repeating: "0", count: 16 - digits.count) + digits).prefix(8))
  }

  private static func path(of url: URL) -> String {
    url.standardizedFileURL.path
  }

  private func record(named key: String) -> SeenRecord? {
    guard let data = try? Data(contentsOf: recordURL(named: key)) else {
      return nil
    }

    return try? JSONDecoder().decode(SeenRecord.self, from: data)
  }

  /// Rewrites the record of a diagram this reader has seen as closed or open; a diagram it has
  /// not seen is left unseen.
  private func setClosed(
    _ closed: Bool,
    _ file: URL,
  ) {
    let key = Self.key(for: file)
    guard let kept = record(named: key),
          let data = try? JSONEncoder().encode(
            SeenRecord(file: kept.file, summary: kept.summary, closed: closed ? true : nil),
          )
    else {
      return
    }

    try? data.write(to: recordURL(named: key), options: .atomic)
  }

  private func diagramURL(named key: String) -> URL {
    folder.appending(path: "\(key).\(DiagramFile.fileExtension)", directoryHint: .notDirectory)
  }

  private func recordURL(named key: String) -> URL {
    folder.appending(path: "\(key).json", directoryHint: .notDirectory)
  }
}

/// What is kept beside a seen copy: the diagram's file, the last summary told, and whether the
/// agent closed it. A record without the flag is open.
private struct SeenRecord: Codable {
  let file: String
  let summary: String?
  let closed: Bool?
}
