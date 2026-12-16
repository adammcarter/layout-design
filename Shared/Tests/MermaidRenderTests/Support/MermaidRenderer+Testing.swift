import WebKit
@testable import MermaidRender

extension MermaidRenderer {
  static func forTesting(
    settings: MermaidRendererSettings = .forTesting,
    clock: any Clock<Duration> = ContinuousClock(),
    locator: any MermaidLibraryLocating = MermaidLibraryLocator(
      searchPlaces: MermaidLibraryLocator.standardPlaces,
    ),
    schemeHandlers: [String: any WKURLSchemeHandler] = [:],
  ) -> MermaidRenderer {
    MermaidRenderer(
      settings: settings,
      clock: clock,
      locator: locator,
      schemeHandlers: schemeHandlers,
    )
  }
}

extension MermaidRendererSettings {
  /// A deadline far past any real render, so a busy test machine never trips it.
  static var forTesting: MermaidRendererSettings {
    var settings = MermaidRendererSettings()
    settings.deadline = .seconds(120)
    return settings
  }
}
