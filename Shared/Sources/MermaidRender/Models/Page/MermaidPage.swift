import Foundation
import WebKit

/// One offscreen web view with Mermaid loaded, ready to draw. It is never put in a window.
///
/// Nothing ever awaits the web view itself: every call to it is handed a completion and then
/// waits on a continuation the page holds, so closing the page ends every wait at once and
/// lets go of the web view, even while the page is busy and will never answer.
@MainActor
final class MermaidPage {
  private static let world = WKContentWorld.world(name: "MermaidRender")
  private static let roomyFrame = CGRect(x: 0, y: 0, width: 1600, height: 1200)
  private static let closedReason = "The page closed before it answered."

  /// Told when the page starts a drawing, just before it parses the text.
  var onDrawingStarted: (@MainActor (Int) -> Void)?
  private(set) var renderCount = 0
  private(set) var isClosed = false
  private var webView: WKWebView?
  private let navigationGuard: MermaidNavigationGuard
  private var nextRequest = 0
  private var drawing: (request: Int, continuation: CheckedContinuation<MermaidAnswer, Never>)?
  private var nextWait = 0
  private var waits: [Int: @MainActor () -> Void] = [:]

  var webViewForTesting: WKWebView? {
    webView
  }

  /// The request whose answer the page waits for, if any.
  var requestInFlightForTesting: Int? {
    drawing?.request
  }

  var isUsable: Bool {
    !isClosed && !navigationGuard.hasContentProcessEnded
  }

  private init(
    webView: WKWebView,
    navigationGuard: MermaidNavigationGuard,
  ) {
    self.webView = webView
    self.navigationGuard = navigationGuard
  }

  /// Makes the page and starts loading it, without waiting for it to load.
  static func make(
    resources: MermaidResources,
    locks: MermaidLocks,
    schemeHandlers: [String: any WKURLSchemeHandler],
  ) async throws(MermaidRenderError) -> MermaidPage {
    let configuration = WKWebViewConfiguration()
    configuration.websiteDataStore = .nonPersistent()
    configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
    for (scheme, handler) in schemeHandlers {
      configuration.setURLSchemeHandler(handler, forURLScheme: scheme)
    }

    let scripts = configuration.userContentController
    for source in [resources.library, resources.bridge] {
      scripts.addUserScript(
        WKUserScript(
          source: source,
          injectionTime: .atDocumentEnd,
          forMainFrameOnly: true,
          in: world,
        ),
      )
    }
    let answers = MermaidAnswerHandler()
    scripts.add(answers, contentWorld: world, name: MermaidAnswerHandler.name)
    if locks.contains(.blockedLoads) {
      try await scripts.add(MermaidLoadBlocker.ruleList())
    }

    let navigationGuard = MermaidNavigationGuard(
      refusesLaterNavigations: locks.contains(.blockedLoads),
    )
    let webView = WKWebView(frame: roomyFrame, configuration: configuration)
    webView.navigationDelegate = navigationGuard
    let page = MermaidPage(webView: webView, navigationGuard: navigationGuard)
    answers.page = page
    navigationGuard.onContentProcessEnded = { [weak page] in
      page?.close()
    }

    webView.loadHTMLString(
      MermaidPageHTML.make(withPolicy: locks.contains(.contentSecurityPolicy)),
      baseURL: nil,
    )
    return page
  }

  /// Waits until the page has loaded and Mermaid has started in it. Closing the page ends the
  /// wait.
  func waitUntilReady() async throws(MermaidRenderError) {
    do throws(MermaidRenderError) {
      try await navigationGuard.waitForLoad()
      let ready = try await call(
        "return (typeof mermaid === 'object' && typeof window.mermaidStartDiagram === 'function')"
          + " ? 'ready' : 'missing'",
        arguments: [:],
      )
      guard ready == "ready" else {
        throw .webViewFailed(reason: "Mermaid did not start in the page.")
      }
    } catch {
      close()
      throw error
    }
  }

  func draw(
    _ source: String,
    appearance: MermaidAppearance,
    settings: MermaidRendererSettings,
  ) async throws(MermaidRenderError) -> MermaidPicture {
    let answer = await start(
      source,
      appearance: appearance,
      textLimit: settings.mermaidTextLimit,
    )

    switch answer {
    case let .drawn(width, height):
      try Self.checkSize(width: width, height: height, limit: settings.maximumPictureSide)
      let picture = try await makePDF(width: width, height: height)
      guard picture.pdf.count <= settings.maximumPDFBytes else {
        throw .tooLarge
      }
      renderCount += 1
      return picture
    case let .refused(message):
      throw .cannotDraw(message: message)
    case .pageClosed:
      throw .webViewFailed(reason: Self.closedReason)
    case let .failed(reason):
      throw .webViewFailed(reason: reason)
    }
  }

  /// Takes the answer to the drawing in flight. An answer for any other request, unknown or
  /// stale, is dropped and never kept.
  func receive(
    _ answer: MermaidAnswer,
    for request: Int,
  ) {
    guard let drawing, drawing.request == request else {
      return
    }
    self.drawing = nil
    drawing.continuation.resume(returning: answer)
  }

  /// Stops the page for good: every wait still open is told so, the web view lets go of its
  /// script handlers, and the page lets go of the web view, which ends its content process.
  func close() {
    guard !isClosed else {
      return
    }
    isClosed = true
    webView?.stopLoading()
    webView?.configuration.userContentController.removeAllScriptMessageHandlers()
    webView?.navigationDelegate = nil
    webView = nil
    navigationGuard.stopWaiting()

    let stranded = drawing
    drawing = nil
    stranded?.continuation.resume(returning: .pageClosed)
    let openWaits = waits.values
    waits = [:]
    for end in openWaits {
      end()
    }
  }

  func runScript(
    _ script: String,
    inPageWorld isInPageWorld: Bool,
  ) async throws(MermaidRenderError) -> String {
    try await call(script, arguments: [:], in: isInPageWorld ? .page : Self.world)
  }

  /// Makes the PDF of the page's top left corner, the given size.
  func makePDF(
    width: Double,
    height: Double,
  ) async throws(MermaidRenderError) -> MermaidPicture {
    webView?.frame = CGRect(
      x: 0,
      y: 0,
      width: max(Self.roomyFrame.width, width),
      height: max(Self.roomyFrame.height, height),
    )

    let configuration = WKPDFConfiguration()
    configuration.rect = CGRect(x: 0, y: 0, width: width, height: height)
    configuration.allowTransparentBackground = true

    let made: Result<Data, MermaidRenderError> = await wait(
      ifClosed: .failure(.webViewFailed(reason: Self.closedReason)),
    ) { webView, finish in
      webView.createPDF(configuration: configuration) { result in
        MainActor.assumeIsolated {
          finish(result.mapError { error in
            .webViewFailed(reason: error.localizedDescription)
          })
        }
      }
    }
    return try MermaidPicture(reading: made.get())
  }

  /// A width or height that is not a number or over the limit is refused before the web view
  /// is made that size; one of zero or less is an empty picture.
  private static func checkSize(
    width: Double,
    height: Double,
    limit: Double,
  ) throws(MermaidRenderError) {
    guard width.isFinite, height.isFinite, width <= limit, height <= limit else {
      throw .tooLarge
    }
    guard width > 0, height > 0 else {
      throw .cannotDraw(message: "Mermaid drew an empty picture.")
    }
  }

  /// Hands the text to the page, which starts drawing it and returns at once, and waits for
  /// the answer it posts back. Nothing waits on the start call itself.
  private func start(
    _ source: String,
    appearance: MermaidAppearance,
    textLimit: Int,
  ) async -> MermaidAnswer {
    guard let webView, !isClosed else {
      return .pageClosed
    }

    nextRequest += 1
    let request = nextRequest
    return await withCheckedContinuation { continuation in
      drawing = (request, continuation)
      webView.callAsyncJavaScript(
        "window.mermaidStartDiagram(request, source, appearance, textLimit); return true",
        arguments: [
          "request": request,
          "source": source,
          "appearance": appearance == .dark ? "dark" : "light",
          "textLimit": textLimit,
        ],
        in: nil,
        in: Self.world,
      ) { [weak self] result in
        MainActor.assumeIsolated {
          if case let .failure(error) = result {
            self?.receive(.failed(reason: error.localizedDescription), for: request)
          }
        }
      }
    }
  }

  private func call(
    _ script: String,
    arguments: [String: Any],
    in world: WKContentWorld = MermaidPage.world,
  ) async throws(MermaidRenderError) -> String {
    let answer: Result<String, MermaidRenderError> = await wait(
      ifClosed: .failure(.webViewFailed(reason: Self.closedReason)),
    ) { webView, finish in
      webView.callAsyncJavaScript(script, arguments: arguments, in: nil, in: world) { result in
        MainActor.assumeIsolated {
          switch result {
          case let .success(value):
            finish(.success(String(describing: value)))
          case let .failure(error):
            finish(.failure(.webViewFailed(reason: error.localizedDescription)))
          }
        }
      }
    }
    return try answer.get()
  }

  /// Starts a call to the web view and waits for it to finish, or for the page to close,
  /// whichever comes first.
  private func wait<Value: Sendable>(
    ifClosed closed: Value,
    starting call: (WKWebView, @escaping @MainActor (Value) -> Void) -> Void,
  ) async -> Value {
    guard let webView, !isClosed else {
      return closed
    }

    nextWait += 1
    let identifier = nextWait
    return await withCheckedContinuation { continuation in
      waits[identifier] = {
        continuation.resume(returning: closed)
      }
      call(webView) { [weak self] value in
        guard self?.waits.removeValue(forKey: identifier) != nil else {
          return
        }
        continuation.resume(returning: value)
      }
    }
  }
}
