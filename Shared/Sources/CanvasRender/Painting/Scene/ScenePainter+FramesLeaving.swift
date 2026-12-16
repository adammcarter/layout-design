import CoreBehaviour
import CoreDiagram
import CoreGeometry

extension ScenePainter {
  /// The scene's frames in its order, each with no frames leaving, and the frames leaving, each
  /// with them: one placed just after the last of the scene's frames that holds it whole, or
  /// first when none does.
  static func frames(
    of scene: DiagramScene,
    with leaving: FramesLeaving?,
  ) -> [(SceneShape, FramesLeaving?)] {
    var frames: [(SceneShape, FramesLeaving?)] = scene.shapes.filter { shape in
      shape.form == .frame
    }
    .map { shape in
      (shape, nil)
    }
    guard let leaving else {
      return frames
    }

    for frame in leaving.frames {
      let host = frames.lastIndex { shape, from in
        from == nil && holds(shape.frame, frame.frame)
      }
      frames.insert((frame, leaving), at: host.map { $0 + 1 } ?? 0)
    }
    return frames
  }

  /// Whether the one rectangle holds the other whole.
  private static func holds(
    _ outer: Rect,
    _ inner: Rect,
  ) -> Bool {
    outer.minX <= inner.minX && outer.minY <= inner.minY && outer.maxX >= inner.maxX
      && outer.maxY >= inner.maxY
  }
}
