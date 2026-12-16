/// What the page said about one drawing.
enum MermaidAnswer {
  case drawn(width: Double, height: Double)
  case refused(message: String)
  case pageClosed
  case failed(reason: String)

  /// The longest message from Mermaid kept, in UTF-16 units. A message can quote the text it
  /// refuses, so a longer one is cut.
  static let messageLimit = 500

  init(_ body: [String: Any]) {
    guard body["ok"] as? Bool == true else {
      let message = body["message"] as? String ?? "Mermaid could not draw this text."
      self = .refused(message: Self.capped(message))
      return
    }
    let width = (body["width"] as? Double) ?? 0
    let height = (body["height"] as? Double) ?? 0
    self = .drawn(width: width, height: height)
  }

  /// The message, or as much of it as fits the limit with an ellipsis, cut between scalars.
  private static func capped(_ message: String) -> String {
    guard message.utf16.count > messageLimit else {
      return message
    }

    var kept = ""
    var units = 0
    for scalar in message.unicodeScalars {
      units += scalar.utf16.count
      guard units < messageLimit else {
        break
      }
      kept.unicodeScalars.append(scalar)
    }
    return kept + "…"
  }
}
