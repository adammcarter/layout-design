/// The verbs that work for a reader, each in its own process of one session.
enum ReaderVerb: CaseIterable, Sendable {
  /// `canvas mcp`, the tool server.
  case mcp

  /// `canvas hook prompt`, the prompt hook.
  case hook

  /// `canvas watch`, the watcher.
  case watch
}
