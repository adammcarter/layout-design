import AppKit
import CoreBehaviour
import CoreGeometry
@testable import CanvasView

/// A canvas in a window that is never shown, with the zoom that reads it. In a window a zoom
/// made with a control glides, as it does on screen.
@MainActor
struct GlideStage {
  /// One look at the canvas as it glides.
  struct Frame {
    /// The zoom the canvas shows.
    let zoom: CGFloat
    /// The zoom the control reads.
    let readout: Double
    /// How far the point being held has moved from the middle of the room, on screen.
    let drift: CGFloat
    /// The corner of the drawing the canvas shows from.
    let origin: CGPoint
  }

  /// Who plays the stage's glides.
  enum Player {
    /// The test, by hand, with `move(to:)` and `play(in:holding:)`. No time passes, so no
    /// part of the way can go unseen however busy the machine is.
    case hand
    /// AppKit's animator, as real time passes, as in the app. Only its end is awaited, with
    /// `glideEnded()`, never a part of the way.
    case animator
  }

  static let room = CGSize(width: 800, height: 600)

  let zoom: CanvasZoom
  let view: CanvasScrollView
  private let window: NSWindow
  private let hand = GlideHand()

  init(
    width: Double,
    height: Double,
    topInset: CGFloat = 0,
    player: Player = .hand,
  ) {
    let view = CanvasScrollView(scene: Self.scene(width: width, height: height))
    self.view = view
    view.automaticallyAdjustsContentInsets = false
    view.contentInsets = NSEdgeInsets(top: topInset, left: 0, bottom: 0, right: 0)
    window = NSWindow(
      contentRect: NSRect(origin: .zero, size: Self.room),
      styleMask: [.borderless],
      backing: .buffered,
      defer: true,
    )
    window.isReleasedWhenClosed = false
    window.contentView = view
    zoom = CanvasZoom()
    zoom.attach(to: view)
    let hand = hand
    switch player {
    case .hand:
      view.glidePlayer = { moveTo, end in
        hand.take(moveTo: moveTo, end: end)
      }
    case .animator:
      view.glidePlayer = { [weak view] _, end in
        view?.animateGlide {
          end()
          hand.noteEnd()
        }
      }
    }
    resize(to: Self.room)
  }

  /// A scene whose canvas area, margin included, is the given size.
  static func scene(
    width: Double,
    height: Double,
  ) -> DiagramScene {
    DiagramScene(
      shapes: [],
      connectors: [],
      notes: [],
      bounds: Rect(x: 0, y: 0, width: width - 80, height: height - 80),
    )
  }

  func resize(to size: CGSize) {
    window.setContentSize(size)
    view.setFrameSize(size)
    view.layoutSubtreeIfNeeded()
  }

  /// Closes the window. A test ends with this, which also keeps the window alive until then.
  func close() {
    window.close()
  }

  /// Moves the glide under way part of the way along, from 0 to 1, without ending it.
  func move(to progress: CGFloat) {
    hand.move(to: progress)
  }

  /// Plays the newest glide to its end by hand: moves it to each of the given number of equal
  /// parts of the way in turn, looking at the canvas at each, then ends it. A glide it replaced
  /// reports its end once the new one is under way, as AppKit's does. None when there is no
  /// glide to play.
  func play(
    in parts: Int = 10,
    holding point: CGPoint? = nil,
  ) -> [Frame] {
    guard hand.isHolding else {
      return []
    }

    var frames: [Frame] = []
    for part in 1 ..< parts {
      hand.move(to: CGFloat(part) / CGFloat(parts))
      hand.endReplaced()
      frames.append(look(holding: point))
    }
    hand.end()
    return frames
  }

  /// Waits for a glide AppKit's animator plays to report its end, on a stage made with
  /// `.animator`. It waits on the end itself, never on a clock.
  func glideEnded() async {
    while view.isGliding {
      await hand.nextEnd()
    }
  }

  /// One look at the canvas, with how far `point` has moved from the middle of the room, or
  /// none moved when there is no point.
  private func look(holding point: CGPoint?) -> Frame {
    let shown = view.magnification
    let now = view.pointUnderMiddle
    let held = point ?? now
    return Frame(
      zoom: shown,
      readout: zoom.scale,
      drift: max(abs(now.x - held.x), abs(now.y - held.y)) * shown,
      origin: view.contentView.bounds.origin,
    )
  }
}

/// Holds the glides the canvas hands over to be played by hand, and moves the newest on only
/// when told, in place of AppKit's animator, whose frames come as real time passes. For a glide
/// AppKit plays, it passes on word of each end.
@MainActor
final class GlideHand {
  private var moveTo: (@MainActor (CGFloat) -> Void)?
  private var finish: (@MainActor () -> Void)?
  private var replaced: [@MainActor () -> Void] = []
  private var waiting: [CheckedContinuation<Void, Never>] = []

  /// Whether a glide is waiting to be played.
  var isHolding: Bool {
    moveTo != nil
  }

  /// Takes over a new glide. One held before is replaced, and still has its end to report.
  func take(
    moveTo: @escaping @MainActor (CGFloat) -> Void,
    end: @escaping @MainActor () -> Void,
  ) {
    if let finish {
      replaced.append(finish)
    }
    self.moveTo = moveTo
    finish = end
  }

  /// Moves the newest glide to a part of the way along, from 0 to 1.
  func move(to progress: CGFloat) {
    moveTo?(progress)
  }

  /// Reports the ends of the glides the newest one replaced, as AppKit does once it is under
  /// way.
  func endReplaced() {
    let ends = replaced
    replaced = []
    for end in ends {
      end()
    }
  }

  /// Ends the newest glide, as AppKit reports a glide's end, and lets it go.
  func end() {
    endReplaced()
    let finish = finish
    moveTo = nil
    self.finish = nil
    finish?()
  }

  /// Passes on that a glide AppKit played has reported its end.
  func noteEnd() {
    let woken = waiting
    waiting = []
    for continuation in woken {
      continuation.resume()
    }
  }

  /// Waits for the next end a glide AppKit plays reports.
  func nextEnd() async {
    await withCheckedContinuation { continuation in
      waiting.append(continuation)
    }
  }
}
