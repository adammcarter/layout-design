#if canImport(AppKit)
  import AppKit

  /// Makes the system's own SF Symbol images.
  public struct SystemSymbolMaker: SymbolMaking {
    /// Creates a maker of the system's symbols.
    public init() {}

    /// The system's SF Symbol for the key, at its size and weight, every layer in its colour.
    public func image(for key: SymbolKey) -> NSImage? {
      guard let color = NSColor(cgColor: key.color) else {
        return nil
      }

      let configuration = NSImage.SymbolConfiguration(
        pointSize: key.pointSize,
        weight: NSFont.Weight(key.weight),
      )
      .applying(NSImage.SymbolConfiguration(paletteColors: [color]))
      return NSImage(systemSymbolName: key.symbolName, accessibilityDescription: nil)?
        .withSymbolConfiguration(configuration)
    }
  }
#endif
