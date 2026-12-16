import Testing
@testable import MermaidRender

extension MermaidWebViewTests {
  /// Loads started by something done in the page after a drawing: a form submitted, a link
  /// followed, a fetch, CSS added. Nothing in a text does these, since no script from it runs
  /// and nothing is clicked; the test does them itself to see which lock governs each. The
  /// outside lock stops every one; the page's policy stops all but a navigation and a fetch
  /// from the renderer's own script world.
  @MainActor
  struct MermaidRendererPageActionLockTests {
    @Test(arguments: PageAction.all, [
      MermaidLocks(),
      .contentSecurityPolicy,
      .blockedLoads,
      .all,
    ])
    func `a load the page starts reaches the probe only where no lock governs it`(
      action: PageAction,
      locks: MermaidLocks,
    ) async throws {
      let probe = ProbeSchemeHandler()
      var settings = MermaidRendererSettings.forTesting
      settings.locks = locks
      let renderer = MermaidRenderer.forTesting(
        settings: settings,
        schemeHandlers: [ProbeSchemeHandler.scheme: probe],
      )

      _ = try await renderer.render(action.source, appearance: .light)
      _ = try? await renderer.runScriptForTesting(
        action.script,
        inPageWorld: action.isInPageWorld,
      )
      _ = try? await renderer.render(MermaidSamples.state, appearance: .light)

      let isStopped = locks.contains(.blockedLoads)
        || (locks.contains(.contentSecurityPolicy) && action.isStoppedByPolicy)
      #expect(probe.hits.isEmpty == isStopped, "\(probe.hits)")
    }
  }
}
