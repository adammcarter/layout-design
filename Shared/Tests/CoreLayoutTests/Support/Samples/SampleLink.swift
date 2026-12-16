import CoreGeometry

/// A link between two boxes of a sample, by their places in the sample's list.
struct SampleLink: Equatable, Sendable {
  /// The box the link starts at.
  let from: Int

  /// The box the link ends at.
  let to: Int

  /// The room the link's label takes; zero when it has none.
  let label: Size
}
