import CoreDiagram

/// How the items in motion are painted at one moment: the items of the scene after that arrive,
/// the items of the scene before that leave, each by its identifier, how far each item a change
/// altered has changed from how the scene before drew it, and how opaque the ring round each item
/// whose content it changed is. Arriving and leaving are kept apart, so an item leaving and one
/// arriving under the same identifier each keep their own look.
public struct MotionLooks: Equatable, Sendable {
  /// The looks of the items of the scene after that are in motion.
  public var arriving: [ItemIdentifier: ItemLook]

  /// The looks of the items of the scene before that leave; only these of it are painted.
  public var leaving: [ItemIdentifier: ItemLook]

  /// How far each item the change altered has changed, from 0, drawn as the scene before drew
  /// it, to 1, drawn as the scene after draws it.
  public var changing: [ItemIdentifier: Double]

  /// How opaque the ring round each item whose content the change changed is, from 0 to 1.
  public var rings: [ItemIdentifier: Double]

  /// Looks for the items arriving, those leaving, those changing and the rings.
  public init(
    arriving: [ItemIdentifier: ItemLook],
    leaving: [ItemIdentifier: ItemLook],
    changing: [ItemIdentifier: Double] = [:],
    rings: [ItemIdentifier: Double] = [:],
  ) {
    self.arriving = arriving
    self.leaving = leaving
    self.changing = changing
    self.rings = rings
  }
}
