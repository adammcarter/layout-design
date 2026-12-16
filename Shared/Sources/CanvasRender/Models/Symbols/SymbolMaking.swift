#if canImport(AppKit)
  import AppKit

  /// Makes an SF Symbol image for a key: the one place a symbol image is made, whether a store
  /// keeps it or a painter with none kept makes it afresh.
  public protocol SymbolMaking: Sendable {
    /// The symbol's image at the key's size and weight, every layer in its colour, made afresh;
    /// nil when the system has no such symbol.
    func image(for key: SymbolKey) -> NSImage?
  }
#endif
