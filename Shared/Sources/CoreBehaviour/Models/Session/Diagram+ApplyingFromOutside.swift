import CoreDiagram

public extension Diagram {
  /// The diagram with a batch of edits from outside a window made, so that nothing moves by
  /// itself: the batch, then a saved place for every shape, note and figure it did not add that
  /// has none, where the scene drew it before the batch, then a saved place for every one it added,
  /// where the scene of that result draws it. Every place saved here is not placed by a person;
  /// a frame that wraps what it holds gets none, and a saved place is never changed.
  ///
  /// A batch into a diagram with no saved place, such as an empty one, is arranged by the
  /// scene, and every place it arranged is then saved, so a later edit moves nothing.
  ///
  /// - Parameters:
  ///   - edits: The batch, made as `applying(_:)` makes it.
  ///   - measurer: Measures text for the scenes, as the window measures it.
  /// - Throws: The `DiagramError` `applying(_:)` gives for the batch. Nothing is changed.
  func applyingFromOutside(
    _ edits: [DiagramEdit],
    measurer: some TextMeasuring,
  ) throws(DiagramError) -> Diagram {
    let drawnBefore = CanvasSession.origins(in: DiagramScene(diagram: self, measurer: measurer))
    let changed = try applying(edits)
    let held = try changed.applying(UnplacedPins.edits(on: changed, origins: drawnBefore))

    let drawnAfter = CanvasSession.origins(in: DiagramScene(diagram: held, measurer: measurer))
    return try held.applying(UnplacedPins.edits(on: held, origins: drawnAfter))
  }
}
