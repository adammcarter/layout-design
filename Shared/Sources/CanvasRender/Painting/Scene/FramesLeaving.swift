import CoreBehaviour
import CoreDiagram

/// The group frames a change is taking away, painted with the scene after rather than over it:
/// from the scene before, each at its look, among the scene's own frames, just after the frame
/// that holds it, if one does, and before everything else the scene paints, so a frame taken
/// away never veils the items that stay, nor vanishes under a frame that stays round it.
public struct FramesLeaving: Equatable {
  /// The scene before, which drew the frames.
  public var scene: DiagramScene

  /// How each frame leaving is painted; a frame with no look is not painted.
  public var looks: [ItemIdentifier: ItemLook]

  /// The frames of the scene before at their looks.
  public init(
    scene: DiagramScene,
    looks: [ItemIdentifier: ItemLook],
  ) {
    self.scene = scene
    self.looks = looks
  }

  /// The frames of the scene before that have a look, in its order.
  var frames: [SceneShape] {
    scene.shapes.filter { shape in
      shape.form == .frame && looks[shape.id] != nil
    }
  }
}
