/// Hears agents' live notes.
public protocol PresenceListening: Sendable {
  /// The notes heard from now on, in the order they arrive. A malformed note, or one over a
  /// limit, is skipped. Listening stops when the stream's consumer stops.
  func messages() -> AsyncStream<PresenceMessage>
}
