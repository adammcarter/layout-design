import CoreBehaviour
import CoreDiagram

/// How the items a change altered are painted at one moment, each in its own place in the
/// painting order: cross-faded from how the scene before drew it, with the pictures its cards
/// were last drawn with, to how the scene after draws it; and the ring round each item whose
/// content the change changed. An item with no progress here is painted as it is.
public struct ChangingLooks: Equatable {
  /// The scene before the change, which drew the altered items as they were.
  public var before: DiagramScene

  /// The pictures the scene before's cards were last drawn with, by the card's id.
  public var pictures: [ItemIdentifier: FigurePicture]

  /// How far each altered item has changed, from 0, drawn as the scene before drew it, to 1,
  /// drawn as the scene after draws it.
  public var progress: [ItemIdentifier: Double]

  /// How opaque the ring round each item whose content changed is, from 0, none, to 1.
  public var rings: [ItemIdentifier: Double]

  /// The looks of the altered items, cross-fading from the scene before, and their rings.
  public init(
    before: DiagramScene,
    pictures: [ItemIdentifier: FigurePicture] = [:],
    progress: [ItemIdentifier: Double] = [:],
    rings: [ItemIdentifier: Double] = [:],
  ) {
    self.before = before
    self.pictures = pictures
    self.progress = progress
    self.rings = rings
  }
}

extension ChangingLooks {
  /// How far the item has changed, while it is part way: none when it is not altered or is drawn
  /// as the scene after draws it.
  func partWay(_ item: ItemIdentifier) -> Double? {
    progress[item].flatMap { value in
      value < 1 ? value : nil
    }
  }

  /// The shape the scene before drew under the identifier, if any.
  func shape(_ item: ItemIdentifier) -> SceneShape? {
    before.shapes.first { shape in
      shape.id == item
    }
  }

  /// The connector the scene before drew under the identifier, if any.
  func connector(_ item: ItemIdentifier) -> SceneConnector? {
    before.connectors.first { connector in
      connector.id == item
    }
  }

  /// The note the scene before drew under the identifier, if any.
  func note(_ item: ItemIdentifier) -> SceneNote? {
    before.notes.first { note in
      note.id == item
    }
  }

  /// The card the scene before drew under the identifier, if any.
  func figure(_ item: ItemIdentifier) -> SceneFigure? {
    before.figures.first { figure in
      figure.id == item
    }
  }
}
