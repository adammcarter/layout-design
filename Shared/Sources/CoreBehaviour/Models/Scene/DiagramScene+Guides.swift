public extension DiagramScene {
  /// The scene with the guides shown, or with none when they are empty. Nothing moves: the
  /// bounds stay, even when a guide reaches past them.
  func showing(guides: [SceneGuide]) -> DiagramScene {
    var scene = self
    scene.guides = guides
    return scene
  }
}
