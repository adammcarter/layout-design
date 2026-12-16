/// Sends an agent's live notes to whoever listens. Sending never fails and never waits for a
/// listener: a note nobody hears is lost.
public protocol PresenceSending: Sendable {
  /// Sends the note.
  ///
  /// - Parameter message: The note to send.
  func send(_ message: PresenceMessage)
}
