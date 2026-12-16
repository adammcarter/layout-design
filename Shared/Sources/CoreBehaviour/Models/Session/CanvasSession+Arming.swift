import CoreDiagram
import CoreGeometry

/// An arrow armed from the one selected shape without a button held, as a control outside the
/// canvas starts one: the pointer's moves draw it, and the next press ends it, dropping it on
/// the shape under the press or calling it off anywhere else.
public extension CanvasSession {
  /// Whether an arrow is armed from a shape and waits for the person's next press: from
  /// `armLink(slop:on:)` until a press ends it, `disarmLink()` calls it off, the shape is
  /// gone, or its drop is saved.
  var isLinkArmed: Bool {
    linking != nil && !isPressing && !isAwaitingSave
  }

  /// The arrow armed from a shape, as the window shows it: a line from the dot's centre to
  /// the pointer and the shape it would join, once the pointer has moved; none otherwise.
  var armedLink: SceneLink? {
    isLinkArmed ? linking?.preview : nil
  }

  /// Arms an arrow from the one selected shape, as a press on its dot starts one but with no
  /// button held: it starts at the dot's centre, six slops out from its side, where a press
  /// grabs the dot, and remembers where every shape and note is now. `slop` is the slop a
  /// press would be given at the canvas's zoom. Nothing happens unless the selection is exactly
  /// one shape and nothing is under way.
  mutating func armLink(
    slop: Double,
    on scene: DiagramScene,
  ) {
    guard isAtRest, linking == nil, let dot = scene.selecting(selection).linkDot else {
      return
    }

    linking = ShapeLink(
      source: dot.shape,
      start: dot.centre(outBy: ShapeLink.dotDistance * slop),
      origins: Self.origins(in: scene),
    )
  }

  /// Calls the armed arrow off, if any, with nothing saved; the selection stays.
  mutating func disarmLink() {
    if isLinkArmed {
      linking = nil
    }
  }

  /// Takes one step of the pointer while an arrow is armed, over the scene of the stored
  /// diagram. A move draws the line to the pointer and finds the shape under it, as a drag from
  /// the dot does. A press on a shape other than the one the arrow starts at drops it there,
  /// to be saved exactly as letting go there after a drag from the dot is; a press anywhere
  /// else calls it off. The press is spent either way: it selects nothing and starts no drag,
  /// resize or selection box. A release and a double-click change nothing.
  mutating func handleArmed(
    _ input: PointerInput,
    on scene: DiagramScene,
    of diagram: Diagram,
  ) {
    guard isLinkArmed else {
      return
    }

    switch input {
    case let .moved(point):
      linking?.move(to: point, on: scene)
    case let .pressed(point, _, _):
      linking?.drop(at: point, on: scene)
      if edits(on: diagram).isEmpty {
        linking = nil
      } else {
        isAwaitingSave = true
      }
    case .released, .doubleClicked:
      return
    }
  }
}
