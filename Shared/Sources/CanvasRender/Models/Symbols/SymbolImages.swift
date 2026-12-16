#if canImport(AppKit)
  import AppKit
#endif
import CoreGraphics

/// The SF Symbol images the canvas paints, each made once, the first time it is asked for, and
/// kept for every later paint. It lives on the main actor, where the canvas draws, and hands a
/// painter a `SymbolImageSet` of the images a paint needs, which the painter only reads. It keeps
/// `limit` images, or every image one request asks for if that is more: past that, it lets go of
/// those asked for least lately, never one asked for now. Makes and keeps nothing where AppKit is
/// absent.
@MainActor
public final class SymbolImages {
  /// How many images a store keeps unless told otherwise: room for each of the seven symbols in
  /// every named colour and the app's own, in light and dark, with room to spare.
  public static let standardLimit = 128

  /// The store every canvas in the app paints through, shared across windows for the life of
  /// the process.
  public static let shared = SymbolImages()

  #if canImport(AppKit)
    private let limit: Int
    private let maker: any SymbolMaking
    private var images: [SymbolKey: (image: NSImage, lastAsked: Int)] = [:]
    private var requests = 0

    /// How many images the store keeps now.
    public var count: Int {
      images.count
    }

    /// Creates an empty store that keeps `limit` images and makes each with the maker, the
    /// system's own symbols unless another is given.
    public init(
      limit: Int = standardLimit,
      maker: any SymbolMaking = SystemSymbolMaker(),
    ) {
      self.limit = max(limit, 1)
      self.maker = maker
    }

    /// Whether the store keeps an image for the key.
    public func keeps(_ key: SymbolKey) -> Bool {
      images[key] != nil
    }

    /// The image of each key: the one kept, or one made now and kept. A key no image can be
    /// made for is left out, and made afresh by the set each time it is painted.
    public func images(for keys: Set<SymbolKey>) -> SymbolImageSet {
      requests += 1
      var found: [SymbolKey: NSImage] = [:]
      for key in keys {
        if let image = images[key]?.image ?? maker.image(for: key) {
          images[key] = (image, requests)
          found[key] = image
        }
      }
      letGo(keeping: max(limit, found.count))
      return SymbolImageSet(images: found, maker: maker)
    }

    /// Lets go of the images asked for least lately until the store keeps no more than the room.
    private func letGo(keeping room: Int) {
      guard images.count > room else {
        return
      }

      let oldest = images.sorted { first, second in
        first.value.lastAsked < second.value.lastAsked
      }
      for (key, _) in oldest.prefix(images.count - room) {
        images[key] = nil
      }
    }
  #else
    /// Creates an empty store; it makes nothing where AppKit is absent.
    public init() {}

    /// No images: none are made where AppKit is absent.
    public func images(for _: Set<SymbolKey>) -> SymbolImageSet {
      SymbolImageSet()
    }
  #endif
}
