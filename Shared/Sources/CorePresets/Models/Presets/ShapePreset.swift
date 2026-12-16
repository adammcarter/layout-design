import CoreDiagram

/// A word for a kind of shape, and the plain properties it stands for.
///
/// A shape made or restyled from a preset remembers the preset's word as its preset name,
/// which is how the kind is read back.
public enum ShapePreset: Hashable, Sendable, CaseIterable {
  /// A person using the system.
  case person

  /// An app or page a person uses.
  case client

  /// A running program.
  case service

  /// Where data rests.
  case datastore

  /// A buffer between producers and consumers.
  case queue

  /// A system outside the one drawn.
  case external

  /// A part inside a service.
  case component

  /// A frame holding other shapes.
  case group

  /// A plain rectangle.
  case rectangle

  /// A plain rectangle with rounded corners.
  case rounded

  /// A plain ellipse.
  case ellipse

  /// A plain diamond.
  case diamond

  /// Words with no outline.
  case text

  /// The preset's word, the same as its case name.
  public var word: String {
    String(describing: self)
  }

  /// The preset named by the word, matched exactly.
  ///
  /// - Throws: `PresetError.unknownShapePreset`, carrying the word, when no preset has it.
  public init(word: String) throws(PresetError) {
    guard let preset = Self.allCases.first(where: { $0.word == word }) else {
      throw .unknownShapePreset(word)
    }

    self = preset
  }

  /// The preset the shape remembers, or nil when it remembers none or one not in this list.
  public init?(describing shape: DiagramShape) {
    guard
      let name = shape.presetName,
      let preset = Self.allCases.first(where: { $0.word == name.rawValue })
    else {
      return nil
    }

    self = preset
  }

  /// A new shape in this preset's look, with no badge, not crossed out, and no position or
  /// size yet.
  public func makeShape(
    id: ItemIdentifier,
    title: String,
    subtitle: String,
    detail: String,
    container: ItemIdentifier?,
  ) -> DiagramShape {
    DiagramShape(
      id: id,
      form: Palette.form(for: self),
      title: title,
      subtitle: subtitle,
      detail: detail,
      icon: Palette.icon(for: self),
      fill: Palette.fill(for: self),
      outline: Palette.outline(for: self),
      cornerRadius: Palette.cornerRadius(for: self),
      badge: nil,
      isCrossedOut: false,
      container: container,
      position: nil,
      size: nil,
      presetName: try? PresetName(validating: word),
    )
  }

  /// Rewrites the shape's form, corner radius, icon, fill, outline and preset name to this
  /// preset's, and keeps everything else.
  public func apply(to shape: inout DiagramShape) {
    shape.form = Palette.form(for: self)
    shape.cornerRadius = Palette.cornerRadius(for: self)
    shape.icon = Palette.icon(for: self)
    shape.fill = Palette.fill(for: self)
    shape.outline = Palette.outline(for: self)
    shape.presetName = try? PresetName(validating: word)
  }
}
