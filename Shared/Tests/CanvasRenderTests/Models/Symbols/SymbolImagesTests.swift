#if canImport(AppKit)
  import AppKit
  import CanvasRender
  import Testing

  @MainActor
  struct SymbolImagesTests {
    private nonisolated static let blue = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)

    private nonisolated static func key(
      _ name: String = "cloud",
      size: Double = 15,
      color: CGColor = blue,
    ) -> SymbolKey {
      SymbolKey(
        symbolName: name,
        pointSize: size,
        weight: Double(NSFont.Weight.medium.rawValue),
        color: color,
      )
    }

    /// Distinct keys of one symbol, each in its own shade of red.
    private static func keys(_ count: Int) -> [SymbolKey] {
      (0 ..< count).map { index in
        key(color: CGColor(srgbRed: Double(index) / 1000, green: 0, blue: 0, alpha: 1))
      }
    }

    @Test
    func `the same key asked for twice gives the one image, made once`() throws {
      let maker = MockSymbolMaker()
      let symbols = SymbolImages(maker: maker)

      let first = try #require(symbols.images(for: [Self.key()]).image(for: Self.key()))
      let second = try #require(symbols.images(for: [Self.key()]).image(for: Self.key()))

      #expect(first === second)
      #expect(maker.keys.count == 1)
    }

    @Test(arguments: ["size", "symbol", "colour"])
    func `a new size, symbol or colour makes a new image`(change: String) throws {
      let other = switch change {
      case "size":
        Self.key(size: 20)
      case "symbol":
        Self.key("person")
      default:
        Self.key(color: CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
      }
      let maker = MockSymbolMaker()
      let symbols = SymbolImages(maker: maker)

      let first = try #require(symbols.images(for: [Self.key()]).image(for: Self.key()))
      let second = try #require(symbols.images(for: [other]).image(for: other))

      #expect(first !== second)
      #expect(maker.keys == [Self.key(), other])
    }

    @Test
    func `the standard store keeps every icon a diagram's named colours can make`() {
      // Seven symbols, each in the seven named colours or the app's own, in light and dark.
      #expect(SymbolImages.standardLimit >= 7 * 8 * 2)
    }

    @Test(arguments: [2, 3, 8])
    func `full, the store lets go of the image used least lately, never one asked for now`(
      limit: Int,
    ) {
      let symbols = SymbolImages(limit: limit, maker: MockSymbolMaker())
      let kept = Self.keys(limit + 1)
      for key in kept.prefix(limit) {
        _ = symbols.images(for: [key])
      }
      _ = symbols.images(for: [kept[0]])

      _ = symbols.images(for: [kept[limit]])

      #expect(symbols.count == limit)
      #expect(symbols.keeps(kept[0]))
      #expect(symbols.keeps(kept[limit]))
      #expect(!symbols.keeps(kept[1]))
    }

    @Test(arguments: [1, 3, 8])
    func `a scene with more icons than the limit keeps them all and never makes one twice`(
      limit: Int,
    ) {
      let maker = MockSymbolMaker()
      let symbols = SymbolImages(limit: limit, maker: maker)
      let keys = Set(Self.keys(limit + 5))

      for _ in 0 ..< 5 {
        _ = symbols.images(for: keys)
      }

      #expect(maker.keys.count == limit + 5)
      #expect(keys.allSatisfy(symbols.keeps))
    }

    @Test
    func `a symbol the system lacks is left out and made afresh each time`() {
      let maker = MockSymbolMaker()
      let symbols = SymbolImages(maker: maker)
      let missing = Self.key("no.such.symbol")

      let first = symbols.images(for: [missing])
      let second = symbols.images(for: [missing])

      #expect(first.image(for: missing) == nil)
      #expect(second.image(for: missing) == nil)
      #expect(maker.keys.count == 4)
    }
  }
#endif
