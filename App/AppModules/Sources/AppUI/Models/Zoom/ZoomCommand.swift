import CanvasView
import CoreGeometry
import SwiftUI

/// One zoom command a menu offers: the View menu's, and the end of the list the zoom pill's
/// percentage opens. Each acts on the zoom of the front window's canvas; Zoom to Selection
/// shows what its diagram has selected, and has no shortcut.
enum ZoomCommand: Hashable, Sendable {
  case zoomIn
  case zoomOut
  case actualSize
  case zoomToSelection
  case zoomToFit

  /// The View menu's zoom commands, in order.
  static let viewMenu: [Self] = [.zoomIn, .zoomOut, .actualSize, .zoomToSelection, .zoomToFit]

  /// The command's title in a menu.
  var title: String {
    switch self {
    case .zoomIn: "Zoom In"
    case .zoomOut: "Zoom Out"
    case .actualSize: "Actual Size"
    case .zoomToSelection: "Zoom to Selection"
    case .zoomToFit: "Zoom to Fit"
    }
  }

  /// The command's shortcut in the View menu, if it has one.
  var shortcut: KeyboardShortcut? {
    switch self {
    case .zoomIn: KeyboardShortcut("+", modifiers: .command)
    case .zoomOut: KeyboardShortcut("-", modifiers: .command)
    case .actualSize: KeyboardShortcut("0", modifiers: .command)
    case .zoomToSelection: nil
    case .zoomToFit: KeyboardShortcut("1", modifiers: .command)
    }
  }

  /// Whether the command can be chosen for a window's zoom, none when no diagram is open, and
  /// the bounds of what its diagram has selected, none when nothing is.
  @MainActor
  func isEnabled(
    zoom: CanvasZoom?,
    selection: Rect?,
  ) -> Bool {
    guard let zoom else {
      return false
    }

    switch self {
    case .zoomIn:
      return zoom.canZoomIn
    case .zoomOut:
      return zoom.canZoomOut
    case .zoomToSelection:
      return selection != nil
    case .actualSize, .zoomToFit:
      return true
    }
  }

  /// Carries the command out on the zoom, with the percentage rolling to its new number.
  @MainActor
  func perform(
    on zoom: CanvasZoom?,
    selection: Rect?,
  ) {
    ZoomMotion.rolling {
      switch self {
      case .zoomIn:
        zoom?.zoomIn()
      case .zoomOut:
        zoom?.zoomOut()
      case .actualSize:
        zoom?.zoom(to: 1)
      case .zoomToSelection:
        if let selection {
          zoom?.zoom(toShow: selection)
        }
      case .zoomToFit:
        zoom?.zoomToFit()
      }
    }
  }
}
