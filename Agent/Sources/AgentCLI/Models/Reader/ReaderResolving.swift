/// Says which reader a verb works for: one id that a session's server, hook and watcher share.
protocol ReaderResolving {
  /// The reader's id for the verb.
  func reader(for verb: ReaderVerb) -> String

  /// The process the watcher works for, whose end ends it; nil when the reader is no process.
  var watchedProcess: Int32? { get }
}
