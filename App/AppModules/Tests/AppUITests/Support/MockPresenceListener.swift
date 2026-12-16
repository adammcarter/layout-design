import AgentPresence

/// A listener in memory: every note the test sends is heard, in order, by the one stream it
/// hands out.
struct MockPresenceListener: PresenceListening {
  private let stream: AsyncStream<PresenceMessage>
  private let continuation: AsyncStream<PresenceMessage>.Continuation

  init() {
    (stream, continuation) = AsyncStream.makeStream(of: PresenceMessage.self)
  }

  /// Hands the note to whoever listens.
  func send(_ message: PresenceMessage) {
    continuation.yield(message)
  }

  func messages() -> AsyncStream<PresenceMessage> {
    stream
  }
}
