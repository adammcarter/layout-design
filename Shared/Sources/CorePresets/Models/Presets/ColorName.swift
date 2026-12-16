import CoreDiagram

/// A word for a colour, which sets a shape's fill and outline colour.
public enum ColorName: Hashable, Sendable, CaseIterable {
  /// Gray.
  case gray

  /// Blue.
  case blue

  /// Green.
  case green

  /// Yellow.
  case yellow

  /// Orange.
  case orange

  /// Red.
  case red

  /// Purple.
  case purple

  /// The colour's word, the same as its case name.
  public var word: String {
    String(describing: self)
  }

  /// The colour named by the word, matched exactly.
  ///
  /// - Throws: `PresetError.unknownColorName`, carrying the word, when no colour has it.
  public init(word: String) throws(PresetError) {
    guard let name = Self.allCases.first(where: { $0.word == word }) else {
      throw .unknownColorName(word)
    }

    self = name
  }

  /// The colour whose fill and outline colour both equal the shape's exactly.
  ///
  /// Nil when no colour matches, and also when the shape shows its own preset's colours:
  /// a shape in its preset's look reports no colour.
  public init?(describing shape: DiagramShape) {
    let matches = Self.allCases.first { name in
      let tint = Palette.tint(for: name)
      return Palette.fill(for: tint) == shape.fill
        && Palette.outline(for: tint).color == shape.outline.color
    }
    guard let name = matches else {
      return nil
    }

    if let preset = ShapePreset(describing: shape),
       Palette.fill(for: preset) == shape.fill,
       Palette.outline(for: preset).color == shape.outline.color
    {
      return nil
    }

    self = name
  }

  /// Rewrites the shape's fill and outline colour, and nothing else.
  public func apply(to shape: inout DiagramShape) {
    let tint = Palette.tint(for: self)
    shape.fill = Palette.fill(for: tint)
    shape.outline.color = Palette.outline(for: tint).color
  }
}
