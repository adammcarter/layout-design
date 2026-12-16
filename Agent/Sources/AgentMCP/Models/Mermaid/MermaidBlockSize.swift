import CoreDiagram
import CoreGeometry

/// The size a Mermaid block is saved at, from the size Mermaid drew its picture at: scaled down
/// evenly until no side is over the most a diagram keeps, then any side under the least raised
/// to it. The painter fits the picture inside whatever size is saved.
enum MermaidBlockSize {
  static func size(
    width: Double,
    height: Double,
  ) -> Size {
    guard width.isFinite, height.isFinite, width > 0, height > 0 else {
      return Size(width: Diagram.minimumShapeSide, height: Diagram.minimumShapeSide)
    }

    let most = Diagram.maximumShapeSide
    let scale = min(1, most / width, most / height)
    return Size(width: side(width * scale), height: side(height * scale))
  }

  /// The side kept within the least and the most, since a scaled side can land a hair over.
  private static func side(_ length: Double) -> Double {
    min(max(length, Diagram.minimumShapeSide), Diagram.maximumShapeSide)
  }
}
