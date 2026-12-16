import AppKit
import CoreBehaviour
import Testing
@testable import CanvasView

/// Where the drawing sits along one axis of the room the window's bars leave.
enum RoomPlace: CustomStringConvertible {
  /// Its start, the left edge across or the top edge down, at the start of the room.
  case start
  /// Its middle at the middle of the room.
  case middle

  var description: String {
    switch self {
    case .start: "start"
    case .middle: "middle"
    }
  }
}

/// A size, of a drawing or of a window, and where the drawing sits on each axis with it.
struct Placing: CustomTestStringConvertible {
  let width: Double
  let height: Double
  let across: RoomPlace
  let down: RoomPlace

  var size: CGSize {
    CGSize(width: width, height: height)
  }

  var testDescription: String {
    "\(Int(width)) by \(Int(height)): \(across) across, \(down) down"
  }
}

extension CanvasScrollView {
  /// A canvas in no window whose drawing, margin included, is the given size, laid out in a
  /// view of the given size with the given bars. Its scroll bars are of the given style,
  /// whatever the Mac's own setting is: by default they float over the drawing, so a bar
  /// never takes room from it.
  static func laidOut(
    width: Double,
    height: Double,
    in size: CGSize = CGSize(width: 800, height: 600),
    insets: NSEdgeInsets = NSEdgeInsetsZero,
    style: NSScroller.Style = .overlay,
  ) -> CanvasScrollView {
    laidOut(
      scene: GlideStage.scene(width: width, height: height),
      in: size,
      insets: insets,
      style: style,
    )
  }

  /// A canvas in no window showing the scene, laid out as above.
  static func laidOut(
    scene: DiagramScene,
    in size: CGSize = CGSize(width: 800, height: 600),
    insets: NSEdgeInsets = NSEdgeInsetsZero,
    style: NSScroller.Style = .overlay,
  ) -> CanvasScrollView {
    let view = CanvasScrollView(scene: scene)
    view.scrollerStyle = style
    view.tile()
    view.automaticallyAdjustsContentInsets = false
    view.contentInsets = insets
    view.resize(to: size)
    return view
  }

  func resize(to size: CGSize) {
    setFrameSize(size)
    layoutSubtreeIfNeeded()
  }

  /// How far, in the view's own points, the drawing's start or middle is from where the room
  /// would put it, across and down. Zero both ways when the drawing sits as asked.
  func miss(
    across: RoomPlace,
    down: RoomPlace,
  ) -> CGPoint {
    let shown = contentView.bounds
    let frame = drawing.frame
    let insets = contentInsets
    let roomWidth = bounds.width - insets.left - insets.right
    let roomHeight = bounds.height - insets.top - insets.bottom
    let seen = CGPoint(
      x: ((across == .start ? frame.minX : frame.midX) - shown.minX) * magnification,
      y: ((down == .start ? frame.minY : frame.midY) - shown.minY) * magnification,
    )
    let wanted = CGPoint(
      x: insets.left + (across == .start ? 0 : roomWidth / 2),
      y: insets.top + (down == .start ? 0 : roomHeight / 2),
    )
    return CGPoint(x: seen.x - wanted.x, y: seen.y - wanted.y)
  }
}
