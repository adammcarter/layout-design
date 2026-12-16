import AgentPresence

/// A channel in memory: every note sent is heard, in order, by the one stream it hands out.
struct InMemoryPresenceChannel: PresenceSending, PresenceListening {
  private let stream: AsyncStream<PresenceMessage>
  private let continuation: AsyncStream<PresenceMessage>.Continuation

  init() {
    (stream, continuation) = AsyncStream.makeStream(of: PresenceMessage.self)
  }

  func send(_ message: PresenceMessage) {
    continuation.yield(message)
  }

  func messages() -> AsyncStream<PresenceMessage> {
    stream
  }

  /// Ends the stream, so a test can drain what was sent.
  func finish() {
    continuation.finish()
  }
}
