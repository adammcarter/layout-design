import AppKit
import CoreBehaviour
import DiagramFiles

/// The pasteboard as one window's diagram uses it. Copy and Cut put a fragment on it as the
/// diagram file's bytes of the app's own type, and nothing else; Paste reads only that type,
/// and anything there that is not a diagram reads as nothing. It also keeps how many times this
/// window has pasted what the pasteboard holds, so each paste lands further on, starting again
/// whenever anything new is put on the pasteboard, from any window or app.
struct DiagramClipboard {
  /// The app's own type for copied diagram items, private to the app, so no other app is
  /// offered them and none needs declaring.
  static let itemsType = NSPasteboard.PasteboardType("com.adammcarter.LayoutDesign.diagram-items")

  /// The pasteboard written and read.
  let pasteboard: NSPasteboard

  /// The pasteboard's count of changes at the last saved paste, and that paste's step.
  private var lastChange: Int?
  private var lastStep = 0

  /// The clipboard over the pasteboard, with nothing pasted yet.
  init(_ pasteboard: NSPasteboard) {
    self.pasteboard = pasteboard
  }

  /// Whether the pasteboard holds data of the app's type, read or not.
  var holdsItems: Bool {
    pasteboard.availableType(from: [Self.itemsType]) != nil
  }

  /// The pasteboard's count of changes now: it goes up whenever anything is put on it.
  var change: Int {
    pasteboard.changeCount
  }

  /// The step the next paste of what the pasteboard holds is: one after the last saved paste
  /// when nothing has been put on the pasteboard since, else 1.
  var nextStep: Int {
    lastChange == change ? lastStep + 1 : 1
  }

  /// Puts the fragment on the pasteboard in place of everything there, as the diagram file's
  /// bytes of the app's type. A fragment that cannot be spelled leaves the pasteboard as it was.
  func write(_ fragment: DiagramFragment) {
    guard let data = try? DiagramFile.encode(fragment.diagram) else {
      return
    }

    pasteboard.clearContents()
    pasteboard.setData(data, forType: Self.itemsType)
  }

  /// The fragment on the pasteboard; none when it holds no data of the app's type, or data
  /// that is not a diagram.
  func read() -> DiagramFragment? {
    guard
      let data = pasteboard.data(forType: Self.itemsType),
      let diagram = try? DiagramFile.decode(data)
    else {
      return nil
    }

    return DiagramFragment(diagram)
  }

  /// Remembers a saved paste: its step, and the pasteboard's count of changes when it was read.
  mutating func pasted(
    step: Int,
    at change: Int,
  ) {
    lastChange = change
    lastStep = step
  }
}
