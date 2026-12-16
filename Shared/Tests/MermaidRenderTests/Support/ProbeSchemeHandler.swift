import WebKit

/// Answers the probe address and records every load that reaches it. No sockets: WebKit hands
/// the load straight to this object. The scheme is `matrix:` because Mermaid's sanitiser keeps
/// only addresses it allows, the way it keeps `https:`, and `matrix:` is one of them that
/// WebKit leaves to the app.
@MainActor
final class ProbeSchemeHandler: NSObject, WKURLSchemeHandler {
  nonisolated static let scheme = "matrix"

  private(set) var hits: [String] = []

  func webView(
    _: WKWebView,
    start urlSchemeTask: any WKURLSchemeTask,
  ) {
    hits.append(urlSchemeTask.request.url?.absoluteString ?? "?")
    urlSchemeTask.didFailWithError(URLError(.resourceUnavailable))
  }

  func webView(
    _: WKWebView,
    stop _: any WKURLSchemeTask,
  ) {}
}
