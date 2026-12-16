import CoreBehaviour
import CoreDiagram
import CoreGraphics

/// The colours the canvas itself owns, as opposed to the colours a diagram stores.
struct CanvasPalette {
  let appearance: CanvasAppearance

  /// The canvas background.
  var canvas: CGColor {
    switch appearance {
    case .light:
      CGColor(srgbRed: 0.965, green: 0.965, blue: 0.972, alpha: 1)
    case .dark:
      CGColor(srgbRed: 0.115, green: 0.115, blue: 0.125, alpha: 1)
    }
  }

  /// A dot of the grid: the ink at a low strength, quiet behind everything on either canvas.
  var gridDot: CGColor {
    ink(opacity: appearance == .light ? 0.24 : 0.28)
  }

  /// A connector's line and heads when the diagram saves no colour for them.
  ///
  /// This and the three below are the app's own colours for parts that save none. They are
  /// a fixed table copied from the system's label colours in each appearance on 2026-12-07
  /// (primary 0.85 in both; secondary 0.50 light, 0.55 dark), not the live system colours,
  /// so a picture is the same on every machine.
  var connectorLine: CGColor {
    ink(opacity: appearance == .light ? 0.37 : 0.41)
  }

  /// An icon when its shape saves no outline colour for it to take.
  var icon: CGColor {
    ink(opacity: appearance == .light ? 0.5 : 0.55)
  }

  /// The fill of a shape that saves none: faint for a frame, and for any other form the
  /// system's grey as an `external` box saves it.
  func fill(of form: ShapeForm) -> CGColor {
    form == .frame ? ink(opacity: 0.02) : gray(opacity: 0.12)
  }

  /// The outline colour of a shape that saves none, by the same split.
  func outline(of form: ShapeForm) -> CGColor {
    form == .frame ? ink(opacity: 0.12) : gray(opacity: 0.22)
  }

  /// The ring round a selected shape when no accent colour is handed in: the system's blue
  /// for each appearance, copied as a fixed value.
  var selection: CGColor {
    switch appearance {
    case .light:
      CGColor(srgbRed: 0, green: 0.478, blue: 1, alpha: 1)
    case .dark:
      CGColor(srgbRed: 0.039, green: 0.518, blue: 1, alpha: 1)
    }
  }

  /// The ring round an item whose content a change from outside changed: the system's grey,
  /// whole, the same in both appearances, so it reads on either canvas and is never the accent.
  var changeRing: CGColor {
    gray(opacity: 1)
  }

  /// A drag's guide: the system's yellow for each appearance, copied as a fixed value on
  /// 2026-12-09 (light 1, 0.8, 0; dark 1, 0.839, 0), so it reads on both canvases, is never
  /// the accent, and a picture is the same on every machine.
  var guide: CGColor {
    switch appearance {
    case .light:
      CGColor(srgbRed: 1, green: 0.8, blue: 0, alpha: 1)
    case .dark:
      CGColor(srgbRed: 1, green: 0.839, blue: 0, alpha: 1)
    }
  }

  /// A note's card.
  var notePaper: CGColor {
    switch appearance {
    case .light:
      CGColor(srgbRed: 1, green: 0.95, blue: 0.7, alpha: 1)
    case .dark:
      CGColor(srgbRed: 0.36, green: 0.33, blue: 0.16, alpha: 1)
    }
  }

  /// A note's pin: the dashed line and the dot.
  var notePin: CGColor {
    switch appearance {
    case .light:
      CGColor(srgbRed: 0.78, green: 0.62, blue: 0.1, alpha: 1)
    case .dark:
      CGColor(srgbRed: 0.85, green: 0.75, blue: 0.35, alpha: 1)
    }
  }

  /// A note's text.
  private var noteInk: CGColor {
    switch appearance {
    case .light:
      CGColor(srgbRed: 0.33, green: 0.27, blue: 0.05, alpha: 1)
    case .dark:
      CGColor(srgbRed: 1, green: 0.95, blue: 0.78, alpha: 1)
    }
  }

  /// The colour a text is drawn in, by its role.
  func textColor(for role: TextRole) -> CGColor {
    switch role {
    case .title:
      ink(opacity: 0.85)
    case .connectorLabel:
      ink(opacity: 0.6)
    case .subtitle,
         .frameTitle,
         .connectorSubtitle:
      ink(opacity: 0.5)
    case .badge:
      CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)
    case .note:
      noteInk
    }
  }

  /// The system's grey at the given strength, the same in both appearances. The numbers
  /// repeat the presets' grey tint, which this layer cannot see, so a plain shape that saves
  /// nothing matches an `external` box: change both together.
  private func gray(opacity: Double) -> CGColor {
    CGColor(srgbRed: 142.0 / 255, green: 142.0 / 255, blue: 147.0 / 255, alpha: opacity)
  }

  /// Black on a light canvas and white on a dark one, at the given strength.
  private func ink(opacity: Double) -> CGColor {
    let level = appearance == .light ? 0.0 : 1.0
    return CGColor(srgbRed: level, green: level, blue: level, alpha: opacity)
  }
}
