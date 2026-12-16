import CoreBehaviour

/// A change from outside as it reached the canvas: the change and the scene it came with.
struct LandedChange {
  let change: OutsideChange
  let scene: DiagramScene

  /// This change and a newer one as one: the two changes folded, on the newer one's scene.
  func folding(_ newer: LandedChange) -> LandedChange {
    LandedChange(change: change.folding(newer.change), scene: newer.scene)
  }
}
