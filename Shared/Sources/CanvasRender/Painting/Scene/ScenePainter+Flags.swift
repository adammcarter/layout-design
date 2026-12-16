import CoreBehaviour
import CoreDiagram
import CoreGraphics
import CoreText

extension ScenePainter {
  /// How round a flag's tab is, in points on screen.
  static let tabCornerRadius = 4.0

  /// Every mark of the layout: each line in its colour, drawn as the change ring is, then each
  /// tab, filled in the colour with the name in white, each kept the same size on screen at any
  /// zoom. Each item's line and the tab on it take the item's opacity, if given, else are
  /// opaque. A colour the colours lack is painted in the change ring's grey.
  func paintFlags(
    _ layout: FlagLayout,
    colors: [AgentFlag.Color: CGColor],
    opacities: [ItemIdentifier: Double]? = nil,
    in context: CGContext,
  ) {
    for outline in layout.outlines {
      strokeRing(
        outline.ring,
        form: outline.form,
        color: colors[outline.color] ?? palette.changeRing,
        opacity: opacities?[outline.item] ?? 1,
        in: context,
      )
    }
    for tab in layout.tabs {
      paintTab(
        tab,
        color: colors[tab.color] ?? palette.changeRing,
        opacity: opacities?[tab.item] ?? 1,
        in: context,
      )
    }
  }

  /// Every flag as drawn at one moment (`FlagMotion`): each line in its colour, once for each
  /// form it passes between at that form's share of its opacity, then each tab, as at rest.
  func paintFlags(
    _ flags: [DrawnFlag],
    colors: [AgentFlag.Color: CGColor],
    in context: CGContext,
  ) {
    for flag in flags {
      let color = colors[flag.color] ?? palette.changeRing
      for line in flag.lines {
        let forms = line.forms.sorted { one, other in
          one.value > other.value
        }
        for (form, share) in forms {
          strokeRing(
            line.ring,
            form: form,
            color: color,
            opacity: line.opacity * share,
            in: context,
          )
        }
      }
    }
    for flag in flags {
      for line in flag.lines {
        if let tab = line.tab {
          paintTab(
            name: tab.name,
            frame: tab.frame,
            color: colors[flag.color] ?? palette.changeRing,
            opacity: tab.opacity,
            in: context,
          )
        }
      }
    }
  }

  /// The agents' flags alone, each where its motion draws it on its way to its items on the
  /// scene, the items at their looks, in the colours: what `paintCanvas` paints over everything,
  /// for a view that paints them above views of its own.
  public func paintFlags(
    _ flags: [AgentFlag],
    motion: FlagMotion,
    scene: DiagramScene,
    looks: [ItemIdentifier: ItemLook] = [:],
    colors: [AgentFlag.Color: CGColor],
    in context: CGContext,
  ) {
    guard !flags.isEmpty || motion.isMoving else {
      return
    }

    paintFlags(
      motion.drawn(toward: flags, scene: scene, zoom: zoom, looks: looks),
      colors: colors,
      in: context,
    )
  }

  /// The areas of the scene the name tabs of the change rings with owners cover, as the rings'
  /// opacities and the owners place them, with room for their smoothing: what a drawing marks
  /// for drawing again, besides the items' own areas, as those rings change.
  public func ringTabAreas(
    rings: [ItemIdentifier: Double],
    owners: [ItemIdentifier: ChangeOwner],
    in scene: DiagramScene,
  ) -> [CGRect] {
    let flags = FlagLayout.ringMarks(rings: rings, owners: owners).flags
    guard !flags.isEmpty else {
      return []
    }

    let slack = 2 / zoom
    return FlagLayout(flags: flags, scene: scene, zoom: zoom).tabs.map { tab in
      tab.frame.insetBy(dx: -slack, dy: -slack)
    }
  }

  /// One tab: a rounded fill in the colour and the name in white, drawn at its size on screen.
  private func paintTab(
    _ tab: FlagLayout.Tab,
    color: CGColor,
    opacity: Double,
    in context: CGContext,
  ) {
    paintTab(name: tab.name, frame: tab.frame, color: color, opacity: opacity, in: context)
  }

  /// A tab of the name in the frame, in the colour at the opacity.
  private func paintTab(
    name: String,
    frame: CGRect,
    color: CGColor,
    opacity: Double,
    in context: CGContext,
  ) {
    guard opacity > 0 else {
      return
    }

    let radius = Self.tabCornerRadius / zoom
    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.setAlpha(opacity)
    context.addPath(
      CGPath(roundedRect: frame, cornerWidth: radius, cornerHeight: radius, transform: nil),
    )
    context.setFillColor(color)
    context.fillPath()

    let line = FlagLayout.line(name, color: CGColor(gray: 1, alpha: 1))
    let font = FlagLayout.font
    let height = CTFontGetAscent(font) + CTFontGetDescent(font)
    context.translateBy(x: frame.minX, y: frame.minY)
    context.scaleBy(x: 1 / zoom, y: 1 / zoom)
    context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
    context.textPosition = CGPoint(
      x: FlagLayout.tabPadding,
      y: (FlagLayout.tabHeight - height) / 2 + CTFontGetAscent(font),
    )
    CTLineDraw(line, context)
  }
}
