import CoreDiagram
import CoreGeometry
import Observation

/// The zoom of one canvas: what a zoom control shows and changes. Give one to a
/// `DiagramCanvas` and it stays in step however the zoom changes: a pinch, a double-tap
/// with two fingers, the window changing size, or the calls below. A zoom made with the calls
/// below glides when the canvas is on screen. Nothing here is saved.
@MainActor
@Observable
public final class CanvasZoom {
  /// The zooms a control offers to jump to, smallest first, where 1 is actual size.
  public static let stops: [Double] = ZoomSteps.all.map(Double.init)

  /// The zoom of the canvas, where 1 is actual size: the zoom it shows or, while it glides,
  /// the zoom it is going to. It reads 1 until a canvas is using this zoom.
  public internal(set) var scale: Double = 1

  /// The stop the zoom is on, or none when it rests between two.
  public var stop: Double? {
    ZoomSteps.stop(at: scale).map(Double.init)
  }

  /// Whether there is a stop above the zoom.
  public var canZoomIn: Bool {
    ZoomSteps.next(above: scale) != nil
  }

  /// Whether there is a stop below the zoom.
  public var canZoomOut: Bool {
    ZoomSteps.next(below: scale) != nil
  }

  /// How many shapes, notes and figures a change from outside changed the content of while no
  /// part of them was in view, and that the person has not seen since. It reads 0 until a canvas
  /// is using this zoom. Nothing here is saved.
  public internal(set) var unseenChanges = 0

  /// Whether each change from outside moves the view, at the zoom it has, by the least pan that
  /// shows whole what the change added or altered. Off to start with; nothing here is saved.
  public var followsChanges = false

  @ObservationIgnored
  private weak var canvas: CanvasScrollView?

  /// Creates a zoom that no canvas is using yet.
  public init() {}

  /// Zooms in to the next stop, about the middle of the window. During a glide that is the
  /// stop after the one the canvas is going to.
  public func zoomIn() {
    guard let canvas, let stop = ZoomSteps.next(above: canvas.zoomHeadedFor) else {
      return
    }

    canvas.zoom(to: stop)
  }

  /// Zooms out to the next stop, about the middle of the window. During a glide that is the
  /// stop before the one the canvas is going to.
  public func zoomOut() {
    guard let canvas, let stop = ZoomSteps.next(below: canvas.zoomHeadedFor) else {
      return
    }

    canvas.zoom(to: stop)
  }

  /// Zooms to the given amount, about the middle of the window. An amount below the smallest
  /// zoom or above the largest goes to that limit.
  public func zoom(to scale: Double) {
    canvas?.zoom(to: scale)
  }

  /// Shows the whole drawing: in the middle, never above 100%, and kept whole as the window
  /// changes size until the person next pans or zooms. A canvas opens at 100% instead.
  public func zoomToFit() {
    canvas?.showWhole()
  }

  /// Shows the given rectangle of the scene, in the scene's units: as large as fits in the
  /// room the window's bars leave with the margin Zoom to Fit leaves round the drawing, held
  /// within the zoom limits, its middle in the middle of the room as far as the canvas may
  /// scroll. It glides there as Zoom to Fit does, and the view is then the person's.
  public func zoom(toShow area: Rect) {
    canvas?.show(area)
  }

  /// Glides to show the items `unseenChanges` counts, never zooming in, as the canvas glides to
  /// items a change from outside added; the view is then the person's and the count is 0.
  public func showUnseenChanges() {
    canvas?.showUnseen()
  }

  /// Shows the shapes, notes and Mermaid cards given, as a line of Recent Changes asks: glides,
  /// always at the zoom the canvas has, by the least pan that shows them whole, centring them
  /// where they do not fit, unless they are wholly in view already; and plays the change ring
  /// round each once it is in view. With
  /// Reduce Motion the view is placed at once and the rings still play. Items the scene does not
  /// hold are left out; with none left, nothing happens. The count of `unseenChanges` is
  /// untouched unless the move brings counted items into view.
  public func show(_ items: Set<ItemIdentifier>) {
    canvas?.show(items)
  }

  /// The part of the scene the window shows, in the scene's units: the room the window's bars
  /// leave, the title bar's included, however the canvas is zoomed and panned, past the drawing
  /// where the window is bigger than it. None until a canvas is using this zoom.
  public var visibleArea: Rect? {
    canvas?.visibleArea
  }

  /// The window's diagram is about to change by a command from outside the canvas, as one of
  /// the app's own menus: as for a command of the Edit menu, the view becomes the person's,
  /// held where it shows the drawing now, so what stays in the drawing stays where it is on
  /// screen; and the canvas takes the keyboard focus unless it has it.
  public func holdForChange() {
    guard let canvas else {
      return
    }

    canvas.holdForCommand()
    if let window = canvas.window, window.firstResponder !== canvas {
      window.makeFirstResponder(canvas)
    }
  }

  /// How far, in the scene's units, a press on the canvas may wander at its zoom and still be a
  /// click: the slop the canvas gives every press, so a control can start what a press starts.
  public var pressSlop: Double {
    CanvasScrollView.clickSlop / scale
  }

  /// Whether the canvas is the one this zoom reads and changes.
  func isAttached(to canvas: CanvasScrollView) -> Bool {
    self.canvas === canvas
  }

  /// Makes the canvas the one this zoom reads and changes, letting go of any other.
  func attach(to canvas: CanvasScrollView) {
    if let old = self.canvas, old.zoom === self {
      old.zoom = nil
    }
    self.canvas = canvas
    canvas.zoom = self
    follow(canvas.zoomHeadedFor)
    followUnseen(canvas.unseen.count)
  }

  /// Takes the canvas's count of changes out of view as the count to read.
  func followUnseen(_ count: Int) {
    if unseenChanges != count {
      unseenChanges = count
    }
  }

  /// Takes the canvas's zoom as the zoom to read.
  func follow(_ magnification: Double) {
    if scale != magnification {
      scale = magnification
    }
  }
}
