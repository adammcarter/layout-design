import WebKit

/// Receives the page's answers in the module's own script world and hands them to the page.
/// It holds the page weakly, so the web view never keeps its owner alive.
@MainActor
final class MermaidAnswerHandler: NSObject, WKScriptMessageHandler {
  static let name = "mermaidRender"

  weak var page: MermaidPage?

  func userContentController(
    _: WKUserContentController,
    didReceive message: WKScriptMessage,
  ) {
    guard
      let body = message.body as? [String: Any],
      let request = (body["request"] as? NSNumber)?.intValue
    else {
      return
    }
    if body["started"] as? Bool == true {
      page?.onDrawingStarted?(request)
      return
    }
    guard let answer = body["answer"] as? [String: Any] else {
      return
    }
    page?.receive(MermaidAnswer(answer), for: request)
  }
}
