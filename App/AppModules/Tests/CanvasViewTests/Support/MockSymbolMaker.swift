#if canImport(AppKit)
  import AppKit
  import CanvasRender
  import Synchronization

  /// Makes the system's symbol images, as the app does, and counts every one it makes: the same
  /// double as CanvasRenderTests' own, which this target cannot see.
  final class MockSymbolMaker: SymbolMaking {
    private let made = Mutex<[SymbolKey]>([])

    /// Every key it has made an image for, in order, repeats included.
    var keys: [SymbolKey] {
      made.withLock { made in
        made
      }
    }

    func image(for key: SymbolKey) -> NSImage? {
      made.withLock { made in
        made.append(key)
      }
      return SystemSymbolMaker().image(for: key)
    }
  }
#endif
