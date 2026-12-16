import Testing
@testable import MermaidRender

extension MermaidWebViewTests {
  /// The page must fetch nothing. A probe address records every load that reaches it; with
  /// both locks off the hostile texts do reach it, and either lock alone stops every one.
  @MainActor
  struct MermaidRendererLockTests {
    static let probe = HostileText.probe

    @Test
    func `with both locks off, the hostile texts that can load reach the probe`() async throws {
      let hits = try await probeHits(locks: [])

      for text in HostileText.all {
        let isReached = hits[text.name]?.isEmpty == false
        #expect(isReached == text.reachesUnlocked, "\(text.name): \(hits[text.name] ?? [])")
      }
      #expect(hits["url() in the page's own CSS"]?.isEmpty == false, "\(hits)")
    }

    @Test(arguments: [
      MermaidLocks.contentSecurityPolicy,
      MermaidLocks.blockedLoads,
      MermaidLocks.all,
    ])
    func `either lock alone keeps every hostile text from fetching`(
      locks: MermaidLocks,
    ) async throws {
      let hits = try await probeHits(locks: locks)

      let fetched = hits.filter { !$0.value.isEmpty }
      #expect(fetched.isEmpty, "\(fetched)")
    }

    /// The page's policy cannot stop a navigation, so the outside lock is what refuses one.
    /// Nothing in a diagram text can start one: no script runs and nothing is clicked.
    @Test(arguments: [
      (locks: MermaidLocks(), isReached: true),
      (locks: MermaidLocks.blockedLoads, isReached: false),
      (locks: MermaidLocks.all, isReached: false),
    ])
    func `a navigation the page starts reaches the probe only with the outside lock off`(
      locks: MermaidLocks,
      isReached: Bool,
    ) async throws {
      let probe = ProbeSchemeHandler()
      var settings = MermaidRendererSettings.forTesting
      settings.locks = locks
      let renderer = MermaidRenderer.forTesting(
        settings: settings,
        schemeHandlers: [ProbeSchemeHandler.scheme: probe],
      )
      _ = try await renderer.render(MermaidSamples.state, appearance: .light)

      _ = try await renderer.runScriptForTesting(Self.followLink)
      _ = try? await renderer.render(MermaidSamples.flowchart, appearance: .light)

      #expect(probe.hits.isEmpty != isReached, "\(probe.hits)")
    }

    /// A base address would turn every relative address in a drawing into one of its choosing.
    @Test(arguments: [
      (locks: MermaidLocks(), isTaken: true),
      (locks: MermaidLocks.contentSecurityPolicy, isTaken: false),
      (locks: MermaidLocks.all, isTaken: false),
    ])
    func `a base address takes hold only without the page's policy`(
      locks: MermaidLocks,
      isTaken: Bool,
    ) async throws {
      var settings = MermaidRendererSettings.forTesting
      settings.locks = locks
      let renderer = MermaidRenderer.forTesting(settings: settings)
      _ = try await renderer.render(MermaidSamples.state, appearance: .light)

      let base = try await renderer.runScriptForTesting(Self.setBase, inPageWorld: true)

      #expect(base.hasPrefix(Self.probe) == isTaken, "\(base)")
    }

    @Test
    func `script in the text never runs`() async throws {
      let renderer = MermaidRenderer.forTesting()
      let mark = "document.body.setAttribute('data-ran', 'yes')"

      _ = try? await renderer.render(
        """
        flowchart LR
          A["<script>\(mark)</script> a"] --> B
          B["<img src=x onerror=\(mark)>"] --> C
          C["<svg onload=\(mark)></svg>"] --> D
        """,
        appearance: .light,
      )
      let ran = try await renderer.runScriptForTesting(
        "return String(document.body.getAttribute('data-ran'))",
      )

      #expect(ran == "null")
    }

    private func probeHits(locks: MermaidLocks) async throws -> [String: [String]] {
      let probe = ProbeSchemeHandler()
      var settings = MermaidRendererSettings.forTesting
      settings.locks = locks
      let renderer = MermaidRenderer.forTesting(
        settings: settings,
        schemeHandlers: [ProbeSchemeHandler.scheme: probe],
      )

      var hits: [String: [String]] = [:]
      for text in HostileText.all {
        let before = probe.hits.count
        _ = try? await renderer.render(text.source, appearance: .light)
        _ = try await renderer.runScriptForTesting(Self.settle)
        hits[text.name] = Array(probe.hits[before...])
      }

      // CSS never reaches the page through Mermaid, so the test puts one there itself.
      let before = probe.hits.count
      _ = try await renderer.runScriptForTesting(Self.styledBox)
      _ = try? await renderer.render(MermaidSamples.state, appearance: .light)
      _ = try await renderer.runScriptForTesting(Self.settle)
      hits["url() in the page's own CSS"] = Array(probe.hits[before...])
      return hits
    }

    private static let styledBox = """
    const box = document.createElement('div');
    box.style.cssText = 'width: 20px; height: 20px; background-image: url(\(probe)/page-css)';
    document.body.appendChild(box);
    return 'added';
    """

    private static let setBase = """
    const base = document.createElement('base');
    base.href = '\(probe)/base/';
    document.head.appendChild(base);
    return document.baseURI;
    """

    private static let followLink = """
    const link = document.createElement('a');
    link.href = '\(probe)/navigation';
    document.body.appendChild(link);
    link.click();
    return 'clicked';
    """

    /// Waits until every image and font in the page has loaded or failed.
    static let settle = """
    await Promise.all(Array.from(document.images, (image) => image.decode().catch(() => null)));
    await document.fonts.ready;
    return 'settled';
    """
  }
}
