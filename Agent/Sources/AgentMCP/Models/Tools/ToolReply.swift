import Foundation

/// What a tool answers: its words, and the PNG it drew, if any.
struct ToolReply {
  let text: String
  var png: Data?
}
