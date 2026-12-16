#if canImport(AppKit)
  import AppKit
#endif

/// The SF Symbol images a painter reads: those made already, by key, and the maker that makes
/// any other afresh each time it is asked. A painter never changes it. Empty where AppKit is
/// absent.
public struct SymbolImageSet: Sendable {
  #if canImport(AppKit)
    private let images: [SymbolKey: NSImage]
    private let maker: any SymbolMaking

    /// Creates a set of the images given, making any other with the maker, the system's own
    /// symbols unless another is given.
    public init(
      images: [SymbolKey: NSImage] = [:],
      maker: any SymbolMaking = SystemSymbolMaker(),
    ) {
      self.images = images
      self.maker = maker
    }

    /// The image made already for the key, or one the maker makes now and nobody keeps.
    public func image(for key: SymbolKey) -> NSImage? {
      images[key] ?? maker.image(for: key)
    }
  #else
    /// Creates an empty set.
    public init() {}
  #endif
}
