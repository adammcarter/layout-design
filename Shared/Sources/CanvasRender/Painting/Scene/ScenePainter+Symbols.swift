#if canImport(AppKit)
  import AppKit
#endif
import CoreBehaviour

public extension ScenePainter {
  internal static let iconPointSize = 15.0

  /// The key of the SF Symbol image the painter draws for the icon: its symbol at the icon's
  /// size, medium weight, in the icon's colour or the app's own. Nil where AppKit is absent.
  func symbolKey(of icon: SceneIcon) -> SymbolKey? {
    #if canImport(AppKit)
      SymbolKey(
        symbolName: icon.icon.symbolName,
        pointSize: Self.iconPointSize,
        weight: Double(NSFont.Weight.medium.rawValue),
        color: color(of: icon),
      )
    #else
      nil
    #endif
  }

  /// This painter, painting each icon of the scenes with the image the store keeps for it, made
  /// once whatever paints it later; an icon of no scene given is made afresh when painted.
  @MainActor
  func keepingSymbols(
    of scenes: [DiagramScene],
    in store: SymbolImages,
  ) -> ScenePainter {
    var painter = self
    painter.symbols = store.images(for: keys(of: scenes.flatMap(\.shapes).compactMap(\.icon)))
    return painter
  }

  private func keys(of icons: [SceneIcon]) -> Set<SymbolKey> {
    Set(icons.compactMap(symbolKey(of:)))
  }
}
