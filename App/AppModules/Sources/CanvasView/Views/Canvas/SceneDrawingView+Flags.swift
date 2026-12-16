import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram

/// The agents' flags as they move (`FlagMotion`): new targets start a move from where each flag
/// is drawn, the seconds that pass move them on, and only the areas a flag covered and covers
/// are drawn again.
extension SceneDrawingView {
  /// The flags were the old ones: each flag whose items changed moves from where it is drawn.
  func retargetFlags(from old: [AgentFlag]) {
    flagMotion.retarget(
      from: old,
      to: flags,
      scene: scene,
      zoom: flagZoom,
      looks: looks,
      isReduced: reducesFlagMotion(),
    )
    markFlagsForDrawing(withRingsBeneath: true)
    flagsRetargeted?()
  }

  /// The scene was the old one: each flag that gains or loses an item moves from where it is
  /// drawn, a lost line fading out where it was and a new one fading in.
  func retargetFlags(scene old: DiagramScene) {
    guard !flags.isEmpty else {
      return
    }

    flagMotion.retarget(
      flags: flags,
      from: old,
      to: scene,
      zoom: flagZoom,
      looks: looks,
      isReduced: reducesFlagMotion(),
    )
    markFlagsForDrawing()
    flagsRetargeted?()
  }

  /// The change rings painted with the rings of a change playing and those of changes unseen,
  /// each at the greater opacity, as the painter merges them.
  func ringsShown(
    changing: ChangingLooks?,
    unseen: [ItemIdentifier: Double],
  ) -> [ItemIdentifier: Double] {
    (changing?.rings ?? [:]).merging(unseen) { one, other in
      max(one, other)
    }
  }

  /// Marks for drawing again where the name tabs of the change rings with owners stood before
  /// and stand after: a tab stands above its item, past the item's own area.
  func markRingTabs(
    before: [ItemIdentifier: Double],
    after: [ItemIdentifier: Double],
  ) {
    guard !ringOwners.isEmpty else {
      return
    }

    let painter = ScenePainter(appearance: canvasAppearance, zoom: flagZoom)
    let origin = CanvasArea.rect(around: scene).origin
    for rings in [before, after] {
      for area in painter.ringTabAreas(rings: rings, owners: ringOwners, in: scene) {
        setNeedsDisplay(area.offsetBy(dx: -origin.x, dy: -origin.y))
      }
    }
  }

  /// Moves the flags on by the seconds.
  func passFlags(_ seconds: Double) {
    flagMotion.pass(seconds)
    markFlagsForDrawing()
  }

  /// Brings every flag to rest on its items.
  func settleFlags() {
    guard flagMotion.isMoving else {
      return
    }

    flagMotion.settle()
    markFlagsForDrawing()
  }

  /// Marks for drawing again, in the flags' view, the areas the flags covered when last drawn and
  /// those they cover now; with the rings beneath, in the drawing too, where a change ring hides
  /// under a flag's targets.
  func markFlagsForDrawing(withRingsBeneath: Bool = false) {
    let now = flagAreasNow
    let areas = flagAreas + now
    fitFlagsView(around: areas)
    let origin = flagsView.frame.origin
    for area in areas {
      flagsView.setNeedsDisplay(area.offsetBy(dx: -origin.x, dy: -origin.y))
      if withRingsBeneath {
        setNeedsDisplay(area)
      }
    }
    flagAreas = now
  }

  /// Lays the flags' view over the drawing and every area given, so a flag standing past the
  /// drawing's edge shows whole.
  func fitFlagsView(around areas: [CGRect]) {
    let frame = areas.reduce(bounds) { frame, area in
      frame.union(area)
    }
    if flagsView.frame != frame {
      flagsView.frame = frame
    }
  }

  /// Paints the flags as drawn now, in the drawing's own points: what the flags' view shows.
  func paintFlags(in context: CGContext) {
    let origin = CanvasArea.rect(around: scene).origin
    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.translateBy(x: -origin.x, y: -origin.y)
    livePainter(for: []).paintFlags(
      flags,
      motion: flagMotion,
      scene: scene,
      looks: looks,
      colors: flagColors,
      in: context,
    )
    flagAreas = flagAreasNow
  }

  /// The areas of the view the flags cover as drawn now.
  var flagAreasNow: [CGRect] {
    guard !flags.isEmpty || flagMotion.isMoving else {
      return []
    }

    let origin = CanvasArea.rect(around: scene).origin
    return flagMotion
      .drawnAreas(toward: flags, scene: scene, zoom: flagZoom, looks: looks)
      .map { area in
        area.offsetBy(dx: -origin.x, dy: -origin.y)
      }
  }

  /// The zoom the canvas shows the drawing at.
  private var flagZoom: Double {
    Double(enclosingScrollView?.magnification ?? 1)
  }
}
