import Foundation

/// Where the tool runs: the environment it was started with and its working directory, which
/// together say which project's diagrams it reaches.
struct ProjectEnvironment: Equatable, Sendable {
  /// The variable Claude Code sets to the project's folder.
  static let projectVariable = "CLAUDE_PROJECT_DIR"

  let variables: [String: String]
  let workingDirectory: URL

  /// The environment and working directory of this process.
  static var current: Self {
    Self(
      variables: ProcessInfo.processInfo.environment,
      workingDirectory: URL(
        fileURLWithPath: FileManager.default.currentDirectoryPath,
        isDirectory: true,
      ),
    )
  }

  /// The project's folder: `CLAUDE_PROJECT_DIR` when it is set, else the working directory.
  var projectFolder: URL {
    guard let path = variables[Self.projectVariable], !path.isEmpty else {
      return workingDirectory
    }

    return URL(fileURLWithPath: path, isDirectory: true)
  }

  /// The folder the project's diagrams live in: `<project>/diagrams`.
  var diagramsFolder: URL {
    projectFolder.appending(path: "diagrams", directoryHint: .isDirectory)
  }

  /// The file a diagram of the name lives in: `<project>/diagrams/<name>.diagram`.
  func fileURL(for name: DiagramName) -> URL {
    diagramsFolder.appending(path: "\(name.rawValue).diagram", directoryHint: .notDirectory)
  }
}
