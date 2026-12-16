#if canImport(AppKit)
  import AppKit
  import CanvasRender
  import CoreBehaviour
  import CoreDiagram
  import CoreGeometry
  import CoreGraphics
  import Testing

  @MainActor
  struct ScenePainterIconTests {
    private nonisolated static let icons: [DiagramIcon] = [
      .person, .window, .hexagon, .cylinder, .tray, .cloud, .puzzle,
    ]

    private static func scene(
      _ icons: [DiagramIcon],
      color: DiagramColor? = nil,
    ) throws -> DiagramScene {
      let shapes = try icons.enumerated().map { index, icon in
        var shape = try SceneSample.shape(
          "s\(index)",
          frame: Rect(x: Double(index % 4) * 50, y: Double(index / 4) * 50, width: 40, height: 40),
          fill: SceneSample.clear,
          hasBase: false,
        )
        shape.icon = SceneIcon(
          icon: icon,
          color: color,
          frame: Rect(
            x: Double(index % 4) * 50 + 9,
            y: Double(index / 4) * 50 + 9,
            width: 22,
            height: 22,
          ),
        )
        return shape
      }
      return SceneSample.scene(shapes)
    }

    private static func painted(
      _ scene: DiagramScene,
      with painter: ScenePainter,
      scale: Double = 1,
    ) throws -> Bitmap {
      var bitmap = Bitmap(width: Int(200 * scale), height: Int(150 * scale))
      let height = Double(bitmap.height)
      try bitmap.draw { context in
        context.translateBy(x: 0, y: height)
        context.scaleBy(x: scale, y: -scale)
        painter.paint(scene, in: context)
      }
      return bitmap
    }

    /// The icon as the painter drew it before it kept its symbol images: made afresh, then drawn.
    private static func paintedAfresh(
      _ icon: SceneIcon,
      appearance: CanvasAppearance,
    ) throws -> Bitmap {
      let color =
        try #require(NSColor(cgColor: ScenePainter(appearance: appearance).color(of: icon)))
      let configuration = NSImage.SymbolConfiguration(pointSize: 15, weight: .medium)
        .applying(NSImage.SymbolConfiguration(paletteColors: [color]))
      let image = try #require(
        NSImage(systemSymbolName: icon.icon.symbolName, accessibilityDescription: nil)?
          .withSymbolConfiguration(configuration),
      )
      var bitmap = Bitmap(width: 200, height: 150)
      try bitmap.drawFlipped { context in
        let frame = icon.frame.cgRect
        let rect = CGRect(
          x: frame.midX - image.size.width / 2,
          y: frame.midY - image.size.height / 2,
          width: image.size.width,
          height: image.size.height,
        )
        NSGraphicsContext.saveGraphicsState()
        defer {
          NSGraphicsContext.restoreGraphicsState()
        }

        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
        image.draw(in: rect)
      }
      return bitmap
    }

    @Test(arguments: icons, [CanvasAppearance.light, .dark])
    func `every icon paints the pixels a symbol made afresh paints, frame after frame`(
      icon: DiagramIcon,
      appearance: CanvasAppearance,
    ) throws {
      let scene = try Self.scene([icon])
      let sceneIcon = try #require(scene.shapes.first?.icon)
      let symbols = SymbolImages()

      let first = try Self.painted(
        scene,
        with: ScenePainter(appearance: appearance).keepingSymbols(of: [scene], in: symbols),
      )
      let second = try Self.painted(
        scene,
        with: ScenePainter(appearance: appearance).keepingSymbols(of: [scene], in: symbols),
      )

      #expect(try first.bytes == Self.paintedAfresh(sceneIcon, appearance: appearance).bytes)
      #expect(second.bytes == first.bytes)
    }

    @Test(arguments: [1, 5, 30])
    func `the maker is asked once per distinct icon however many frames paint it`(
      frames: Int,
    ) throws {
      let maker = MockSymbolMaker()
      let symbols = SymbolImages(maker: maker)
      let scene = try Self.scene([.person, .cloud, .person, .cylinder, .cloud, .person])

      for _ in 0 ..< frames {
        _ = try Self.painted(
          scene,
          with: ScenePainter(appearance: .light).keepingSymbols(of: [scene], in: symbols),
        )
      }

      #expect(maker.keys.count == 3)
      #expect(Set(maker.keys.map(\.symbolName)) == ["person", "cloud", "cylinder"])
    }

    @Test
    func `a new appearance makes a new image for an icon with no colour of its own`() throws {
      let maker = MockSymbolMaker()
      let symbols = SymbolImages(maker: maker)
      let scene = try Self.scene([.hexagon])

      _ = try Self.painted(
        scene,
        with: ScenePainter(appearance: .light).keepingSymbols(of: [scene], in: symbols),
      )
      _ = try Self.painted(
        scene,
        with: ScenePainter(appearance: .dark).keepingSymbols(of: [scene], in: symbols),
      )
      _ = try Self.painted(
        scene,
        with: ScenePainter(appearance: .light).keepingSymbols(of: [scene], in: symbols),
      )

      #expect(maker.keys.count == 2)
    }

    @Test
    func `an icon of a scene the store was not asked about is made afresh by its maker`() throws {
      let maker = MockSymbolMaker()
      let scene = try Self.scene([.cloud])
      let painter = ScenePainter(appearance: .light)
        .keepingSymbols(of: [], in: SymbolImages(maker: maker))

      let bitmap = try Self.painted(scene, with: painter)

      #expect(try bitmap.bytes == Self.painted(scene, with: ScenePainter(appearance: .light)).bytes)
      #expect(maker.keys.count == 1)
    }

    @Test(arguments: [1, 5])
    func `a painter with no store makes each icon afresh at every paint, as a picture does`(
      paints: Int,
    ) throws {
      let maker = MockSymbolMaker()
      let scene = try Self.scene([.person, .cloud, .cylinder])
      let painter = ScenePainter(appearance: .light, symbols: SymbolImageSet(maker: maker))

      for _ in 0 ..< paints {
        _ = try Self.painted(scene, with: painter)
      }

      #expect(maker.keys.count == 3 * paints)
    }

    @Test
    func `nothing is made for a scene with no icons`() throws {
      let maker = MockSymbolMaker()
      let shape = try SceneSample.shape(frame: Rect(x: 10, y: 10, width: 40, height: 40))

      let scene = SceneSample.scene([shape])
      _ = try Self.painted(
        scene,
        with: ScenePainter(appearance: .light)
          .keepingSymbols(of: [scene], in: SymbolImages(maker: maker)),
      )

      #expect(maker.keys.isEmpty)
    }

    @Test
    func `an icon kept from a small paint is as sharp at twice the scale as one made there`(
    ) throws {
      let scene = try Self.scene(Self.icons, color: SceneSample.blue)
      let symbols = SymbolImages()
      _ = try Self.painted(
        scene,
        with: ScenePainter(appearance: .light).keepingSymbols(of: [scene], in: symbols),
      )

      let kept = try Self.painted(
        scene,
        with: ScenePainter(appearance: .light).keepingSymbols(of: [scene], in: symbols),
        scale: 2,
      )
      let fresh = try Self.painted(
        scene,
        with: ScenePainter(appearance: .light).keepingSymbols(of: [scene], in: SymbolImages()),
        scale: 2,
      )

      #expect(kept.bytes == fresh.bytes)
    }
  }
#endif
