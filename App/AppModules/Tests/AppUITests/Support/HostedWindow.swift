import AppKit
import SwiftUI

/// A view hosted as the content of a document-like window that is never shown: titled, with
/// its content running under a unified title bar and toolbar, and the toolbar and title the
/// view declares bridged to the window as a scene would.
@MainActor
struct HostedWindow {
  let window: NSWindow
  let host: NSView

  /// The toolbar's items other than the system's spaces, in order.
  var items: [NSToolbarItem] {
    (window.toolbar?.items ?? []).filter { item in
      item.itemIdentifier != .flexibleSpace && item.itemIdentifier != .space
    }
  }

  /// The item with the label, if any.
  func item(labelled label: String) -> NSToolbarItem? {
    items.first { $0.label == label }
  }

  /// Lays the hosted view out again, as the window would before drawing.
  func layout() {
    host.layoutSubtreeIfNeeded()
  }

  init(
    _ view: some View,
    title: String = "Diagram",
  ) {
    let window = NSWindow(
      contentRect: CGRect(x: 0, y: 0, width: 800, height: 600),
      styleMask: [.titled, .fullSizeContentView, .unifiedTitleAndToolbar],
      backing: .buffered,
      defer: true,
    )
    window.isReleasedWhenClosed = false
    window.title = title
    let host = NSHostingView(rootView: view)
    host.sceneBridgingOptions = [.toolbars, .title]
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    self.window = window
    self.host = host
  }
}
