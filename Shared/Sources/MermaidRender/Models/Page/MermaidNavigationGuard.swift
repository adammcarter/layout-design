import WebKit

/// Lets the page's own first load through and refuses every navigation after it. Also says
/// when the page has loaded, and whether its content process has ended.
@MainActor
final class MermaidNavigationGuard: NSObject, WKNavigationDelegate {
  private(set) var hasContentProcessEnded = false
  var onContentProcessEnded: (@MainActor () -> Void)?
  private let refusesLaterNavigations: Bool
  private var hasAllowedPage = false
  private var loadResult: Result<Void, MermaidRenderError>?
  private var loadWaiter: CheckedContinuation<Result<Void, MermaidRenderError>, Never>?

  init(refusesLaterNavigations: Bool) {
    self.refusesLaterNavigations = refusesLaterNavigations
  }

  func waitForLoad() async throws(MermaidRenderError) {
    if let loadResult {
      return try loadResult.get()
    }
    let result = await withCheckedContinuation { continuation in
      loadWaiter = continuation
    }
    try result.get()
  }

  /// Ends a wait for the load: the page is closing.
  func stopWaiting() {
    finishLoad(.failure(.webViewFailed(reason: "The page closed before it loaded.")))
  }

  func webView(
    _: WKWebView,
    decidePolicyFor _: WKNavigationAction,
  ) async -> WKNavigationActionPolicy {
    if !hasAllowedPage {
      hasAllowedPage = true
      return .allow
    }
    return refusesLaterNavigations ? .cancel : .allow
  }

  func webView(
    _: WKWebView,
    didFinish _: WKNavigation?,
  ) {
    finishLoad(.success(()))
  }

  func webView(
    _: WKWebView,
    didFail _: WKNavigation?,
    withError error: any Error,
  ) {
    finishLoad(.failure(.webViewFailed(reason: error.localizedDescription)))
  }

  func webView(
    _: WKWebView,
    didFailProvisionalNavigation _: WKNavigation?,
    withError error: any Error,
  ) {
    finishLoad(.failure(.webViewFailed(reason: error.localizedDescription)))
  }

  func webViewWebContentProcessDidTerminate(_: WKWebView) {
    hasContentProcessEnded = true
    finishLoad(.failure(.webViewFailed(reason: "The page's content process ended.")))
    onContentProcessEnded?()
  }

  private func finishLoad(_ result: Result<Void, MermaidRenderError>) {
    guard loadResult == nil else {
      return
    }
    loadResult = result
    loadWaiter?.resume(returning: result)
    loadWaiter = nil
  }
}
