#if canImport(AppKit)
  import AppKit
#endif
import CoreBehaviour
import CoreGraphics

extension ScenePainter {
  /// The colour the icon is drawn in: its own, or the app's own when it has none.
  public func color(of icon: SceneIcon) -> CGColor {
    icon.color?.cgColor ?? palette.icon
  }

  /// The icon's SF Symbol, medium weight, centred in its frame and tinted in the icon's
  /// colour, or in the app's own when it has none: the image the painter's set holds for it, or
  /// one its maker makes afresh. Only drawn where AppKit is present.
  func paintIcon(
    _ icon: SceneIcon,
    in context: CGContext,
  ) {
    #if canImport(AppKit)
      guard let key = symbolKey(of: icon), let image = symbols.image(for: key) else {
        return
      }

      let frame = icon.frame.cgRect
      let size = image.size
      let rect = CGRect(
        x: frame.midX - size.width / 2,
        y: frame.midY - size.height / 2,
        width: size.width,
        height: size.height,
      )

      NSGraphicsContext.saveGraphicsState()
      defer {
        NSGraphicsContext.restoreGraphicsState()
      }

      NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
      image.draw(in: rect)
    #endif
  }
}
