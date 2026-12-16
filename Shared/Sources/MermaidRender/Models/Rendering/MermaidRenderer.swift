import WebKit

/// Draws Mermaid text with the bundled library in one offscreen web view, one render at a
/// time. The page can fetch nothing, and nothing is shown or printed.
@MainActor
public final class MermaidRenderer: MermaidRendering {
  /// The longest text accepted, in UTF-16 code units as Mermaid counts them. It is checked
  /// before Mermaid sees the text.
  public nonisolated static let maximumSourceLength = 20000

  /// The widest or tallest picture accepted, in points. A card is at most 2000 points a side
  /// and the painter fits the picture to it, so this is eight times what any card shows.
  public nonisolated static let maximumPictureSide: Double = 16000

  /// The largest PDF accepted, in bytes. The longest texts Mermaid draws make PDFs of tens of
  /// kilobytes, so this is generous, and still keeps a hostile picture from filling memory.
  public nonisolated static let maximumPDFBytes = 8 * 1024 * 1024

  private(set) var webViewsStarted = 0
  private let settings: MermaidRendererSettings
  private let clock: any Clock<Duration>
  private let locator: any MermaidLibraryLocating
  private let schemeHandlers: [String: any WKURLSchemeHandler]
  private var resources: MermaidResources?
  private var page: MermaidPage?
  private var generation = 0
  private var isRendering = false
  private var isTextSent = false
  private var nextTurn = 0
  private var turns: [(number: Int, continuation: CheckedContinuation<Bool, Never>)] = []
  private var breaker: MermaidTimeOutBreaker
  private let elapsed: @MainActor () -> Duration

  /// Told when a page starts a drawing, just before it parses the text.
  var onDrawingStartedForTesting: (@MainActor (Int) -> Void)?

  /// How many drawings the pages have started.
  private(set) var drawingsStartedForTesting = 0

  /// How many renders are waiting their turn.
  var queuedRendersForTesting: Int {
    turns.count
  }

  /// Makes a renderer that finds the bundled library beside the program or in its bundle.
  public convenience init() {
    self.init(
      settings: MermaidRendererSettings(),
      clock: ContinuousClock(),
      locator: MermaidLibraryLocator(searchPlaces: MermaidLibraryLocator.standardPlaces),
      schemeHandlers: [:],
    )
  }

  init(
    settings: MermaidRendererSettings,
    clock: any Clock<Duration>,
    locator: any MermaidLibraryLocating,
    schemeHandlers: [String: any WKURLSchemeHandler],
  ) {
    self.settings = settings
    self.clock = clock
    self.locator = locator
    self.schemeHandlers = schemeHandlers
    breaker = MermaidTimeOutBreaker(
      limit: settings.timeOutsBeforePause,
      window: settings.timeOutWindow,
      coolOff: settings.pauseAfterTimeOuts,
    )
    elapsed = Self.stopwatch(clock)
  }

  /// Draws `source` in the given appearance, or says why it cannot. Renders wait their turn;
  /// a caller cancelled while waiting leaves without drawing, and one cancelled while drawing
  /// gets `cancelled` at once. A text that uses YAML anchors or aliases, in front matter or in
  /// shape data, is refused before any page sees it, and every render is refused with `paused`
  /// for a while after several within a few minutes left a page busy.
  public func render(
    _ source: String,
    appearance: MermaidAppearance,
  ) async throws(MermaidRenderError) -> MermaidPicture {
    if source.allSatisfy(\.isWhitespace) {
      throw .blank
    }
    if source.utf16.count > Self.maximumSourceLength {
      throw .tooLong(limit: Self.maximumSourceLength)
    }
    if settings.refusesYAMLReferences, MermaidYAMLReferences.isFound(in: source) {
      throw .cannotDraw(message: MermaidYAMLReferences.refusal)
    }
    guard !breaker.isOpen(at: elapsed()) else {
      throw .paused
    }

    guard await takeTurn() else {
      throw .cancelled
    }
    defer {
      passTurn()
    }
    guard !Task.isCancelled else {
      throw .cancelled
    }
    guard !breaker.isOpen(at: elapsed()) else {
      throw .paused
    }

    let result = await renderInTurn(source, appearance: appearance)
    if Self.mayLeavePageBusy(result, wasTextSent: isTextSent) {
      breaker.recordBusyPage(at: elapsed())
    }
    return try result.get()
  }

  var pageForTesting: MermaidPage? {
    page
  }

  func runScriptForTesting(
    _ script: String,
    inPageWorld isInPageWorld: Bool = false,
  ) async throws(MermaidRenderError) -> String {
    guard let page else {
      throw .webViewFailed(reason: "No page is running.")
    }
    return try await page.runScript(script, inPageWorld: isInPageWorld)
  }

  /// Waits for this render's turn: true when it has it, false when its caller was cancelled
  /// while it waited.
  private func takeTurn() async -> Bool {
    guard isRendering else {
      isRendering = true
      return true
    }

    nextTurn += 1
    let number = nextTurn
    return await withTaskCancellationHandler {
      await withCheckedContinuation { continuation in
        if Task.isCancelled {
          continuation.resume(returning: false)
        } else {
          turns.append((number, continuation))
        }
      }
    } onCancel: {
      Task { @MainActor in
        self.leaveQueue(number)
      }
    }
  }

  private func leaveQueue(_ number: Int) {
    guard let index = turns.firstIndex(where: { $0.number == number }) else {
      return
    }
    turns.remove(at: index).continuation.resume(returning: false)
  }

  private func passTurn() {
    if turns.isEmpty {
      isRendering = false
    } else {
      turns.removeFirst().continuation.resume(returning: true)
    }
  }

  private func renderInTurn(
    _ source: String,
    appearance: MermaidAppearance,
  ) async -> Result<MermaidPicture, MermaidRenderError> {
    let resources: MermaidResources
    do {
      resources = try loadResources()
    } catch {
      return .failure(error)
    }

    let startedIn = generation
    isTextSent = false
    var result = await MermaidRenderRace().run(deadline: settings.deadline, clock: clock) {
      await self.draw(
        source,
        appearance: appearance,
        resources: resources,
        generation: startedIn,
      )
    }

    if case .failure(.timedOut) = result, !isTextSent {
      result = .failure(.webViewFailed(reason: "The web view did not start in time."))
    }
    if case let .failure(error) = result, Self.leavesPageUnusable(error) {
      generation += 1
      dropPage()
    }
    return result
  }

  private func draw(
    _ source: String,
    appearance: MermaidAppearance,
    resources: MermaidResources,
    generation startedIn: Int,
  ) async -> Result<MermaidPicture, MermaidRenderError> {
    do {
      let page = try await currentPage(resources: resources, generation: startedIn)
      isTextSent = true
      let picture = try await page.draw(source, appearance: appearance, settings: settings)
      if page.renderCount >= settings.rendersPerWebView, self.page === page {
        dropPage()
      }
      return .success(picture)
    } catch {
      return .failure(error)
    }
  }

  private func currentPage(
    resources: MermaidResources,
    generation startedIn: Int,
  ) async throws(MermaidRenderError) -> MermaidPage {
    if let page, page.isUsable {
      return page
    }

    dropPage()
    webViewsStarted += 1
    let started = try await MermaidPage.make(
      resources: resources,
      locks: settings.locks,
      schemeHandlers: schemeHandlers,
    )
    guard startedIn == generation else {
      started.close()
      throw .webViewFailed(reason: "The web view did not start in time.")
    }
    started.onDrawingStarted = { [weak self] request in
      self?.drawingsStartedForTesting += 1
      self?.onDrawingStartedForTesting?(request)
    }
    page = started
    try await started.waitUntilReady()
    return started
  }

  private func dropPage() {
    page?.close()
    page = nil
  }

  private func loadResources() throws(MermaidRenderError) -> MermaidResources {
    if let resources {
      return resources
    }
    let found = try locator.loadResources()
    resources = found
    return found
  }

  /// Whether a render ended in a way that may leave its page's content process busy with the
  /// text: it ran out of time, or its page failed after it was given the text.
  private static func mayLeavePageBusy(
    _ result: Result<MermaidPicture, MermaidRenderError>,
    wasTextSent: Bool,
  ) -> Bool {
    switch result {
    case .failure(.timedOut):
      true
    case .failure(.webViewFailed):
      wasTextSent
    case .success, .failure:
      false
    }
  }

  private static func leavesPageUnusable(_ error: MermaidRenderError) -> Bool {
    switch error {
    case .timedOut, .webViewFailed, .cancelled:
      true
    case .blank, .tooLong, .cannotDraw, .libraryMissing, .tooLarge, .paused:
      false
    }
  }

  /// How long has passed on `clock` since this was called.
  private static func stopwatch(_ clock: some Clock<Duration>) -> @MainActor () -> Duration {
    let start = clock.now
    return {
      start.duration(to: clock.now)
    }
  }
}
