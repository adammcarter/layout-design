#if os(macOS)
  import Foundation

  /// The live notes over the Mac's distributed notification center: one fixed name, each note
  /// one JSON string in the user info, posted to be delivered at once and observed to be
  /// delivered at once, so an app that is not in front still hears it.
  public struct DistributedPresenceChannel: PresenceSending, PresenceListening {
    /// The notification's name.
    static let name = Notification.Name("com.adammcarter.LayoutDesign.agentPresence")

    /// The user info key the note's JSON travels under.
    static let messageKey = "message"

    /// Creates the channel.
    public init() {}

    /// Posts the note, unless it cannot be encoded within its limits.
    ///
    /// - Parameter message: The note to post.
    public func send(_ message: PresenceMessage) {
      guard let json = message.encodedJSON(), json.utf8.count <= PresenceMessage.maximumJSONSize
      else {
        return
      }

      DistributedNotificationCenter.default().postNotificationName(
        Self.name,
        object: nil,
        userInfo: [Self.messageKey: json],
        deliverImmediately: true,
      )
    }

    /// The notes posted from now on, by any process, until the stream's consumer stops.
    public func messages() -> AsyncStream<PresenceMessage> {
      let (stream, continuation) = AsyncStream.makeStream(of: PresenceMessage.self)
      let observer = PresenceObserver(continuation: continuation)
      DistributedNotificationCenter.default().addObserver(
        observer,
        selector: #selector(PresenceObserver.receive(_:)),
        name: Self.name,
        object: nil,
        suspensionBehavior: .deliverImmediately,
      )
      continuation.onTermination = { _ in
        DistributedNotificationCenter.default().removeObserver(observer)
      }
      return stream
    }
  }
#endif
