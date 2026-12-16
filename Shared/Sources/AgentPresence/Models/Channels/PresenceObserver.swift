#if os(macOS)
  import Foundation

  /// Receives the distributed notification and hands each well-formed note to one stream.
  final class PresenceObserver: NSObject, Sendable {
    private let continuation: AsyncStream<PresenceMessage>.Continuation

    init(continuation: AsyncStream<PresenceMessage>.Continuation) {
      self.continuation = continuation
    }

    @objc
    func receive(_ notification: Notification) {
      guard let json = notification.userInfo?[DistributedPresenceChannel.messageKey] as? String,
            let message = PresenceMessage(json: json)
      else {
        return
      }

      continuation.yield(message)
    }
  }
#endif
