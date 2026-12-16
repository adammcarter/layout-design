import Foundation

/// The reader is the session's main Claude Code process, the one thing its server, hook and
/// watcher can all name. `CANVAS_READER`, when set, wins, for tests. The server and the hook
/// are started by that process, so it is their parent. The watcher is started through a shell,
/// so its parent is the shell; Claude Code gives it the process in `CLAUDE_PID`. The server
/// does not get `CLAUDE_PID`, and one it inherits can be stale, so it never reads it. The
/// session id is not used: the hook gets a new one after /clear while the server and the
/// watcher keep the old one.
struct ProcessReaderResolver: ReaderResolving {
  /// The variable that names the reader outright.
  static let readerVariable = "CANVAS_READER"

  /// The variable Claude Code sets to its own process id for the watcher.
  static let claudeProcessVariable = "CLAUDE_PID"

  let variables: [String: String]
  let parentProcess: Int32

  /// The environment and parent of this process.
  static var current: Self {
    Self(variables: ProcessInfo.processInfo.environment, parentProcess: getppid())
  }

  func reader(for verb: ReaderVerb) -> String {
    if let reader = value(of: Self.readerVariable) {
      return reader
    }

    switch verb {
    case .mcp, .hook:
      return "pid-\(parentProcess)"
    case .watch:
      return "pid-\(value(of: Self.claudeProcessVariable) ?? String(parentProcess))"
    }
  }

  /// The process the watcher works for, whose end ends it: `CLAUDE_PID` when it is a process
  /// id, else the parent. Nil when `CANVAS_READER` names the reader, since that reader is no
  /// process.
  var watchedProcess: Int32? {
    guard value(of: Self.readerVariable) == nil else {
      return nil
    }

    if let claude = value(of: Self.claudeProcessVariable).flatMap(Int32.init), claude > 0 {
      return claude
    }
    return parentProcess
  }

  private func value(of variable: String) -> String? {
    guard let value = variables[variable], !value.isEmpty else {
      return nil
    }

    return value
  }
}
