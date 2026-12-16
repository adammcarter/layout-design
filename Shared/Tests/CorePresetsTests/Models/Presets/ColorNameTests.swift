import CoreDiagram
import CorePresets
import Testing

struct ColorNameTests {
  @Test(arguments: ColorName.allCases)
  func `a word turns back into its colour`(color: ColorName) throws {
    #expect(try ColorName(word: color.word) == color)
  }

  @Test(arguments: ["", "Red", "grey", "teal", "pink", "red "])
  func `an unknown word is refused carrying the word`(word: String) {
    #expect(throws: PresetError.unknownColorName(word)) {
      try ColorName(word: word)
    }
  }

  @Test(arguments: ShapePreset.allCases)
  func `a preset's own colour reports no colour`(preset: ShapePreset) throws {
    #expect(try ColorName(describing: Sample.shape(preset)) == nil)
  }

  @Test(
    arguments: ShapePreset.allCases,
    ColorName.allCases,
  )
  func `a colour other than the preset's own reads back with the kind kept`(
    preset: ShapePreset,
    color: ColorName,
  ) throws {
    let made = try Sample.shape(preset)
    var shape = made

    color.apply(to: &shape)

    let isOwnColor = shape.fill == made.fill && shape.outline.color == made.outline.color
    #expect(ColorName(describing: shape) == (isOwnColor ? nil : color))
    #expect(ShapePreset(describing: shape) == preset)
  }

  @Test(arguments: [ShapePreset.rectangle, .rounded, .ellipse, .diamond, .text])
  func `a plain shape in gray reads back as gray`(preset: ShapePreset) throws {
    var shape = try Sample.shape(preset)

    ColorName.gray.apply(to: &shape)

    #expect(ShapePreset(describing: shape) == preset)
    #expect(ColorName(describing: shape) == .gray)
  }

  @Test
  func `a service in red reads back as a red service`() throws {
    var shape = try Sample.shape(.service)

    ColorName.red.apply(to: &shape)

    #expect(ShapePreset(describing: shape) == .service)
    #expect(ColorName(describing: shape) == .red)
  }

  @Test(arguments: ColorName.allCases)
  func `a shape with no preset reports any colour it shows`(color: ColorName) throws {
    var shape = try Sample.shape(.rounded)
    shape.presetName = nil

    color.apply(to: &shape)

    #expect(ColorName(describing: shape) == color)
  }

  @Test(arguments: ColorName.allCases)
  func `apply changes only the fill and outline colour`(color: ColorName) throws {
    let original = try Sample.shape(.diamond)
    var shape = original

    color.apply(to: &shape)

    shape.fill = original.fill
    shape.outline.color = original.outline.color
    #expect(shape == original)
  }

  @Test(arguments: ColorName.allCases)
  func `a fill that matches but an outline that does not reports no colour`(
    color: ColorName,
  ) throws {
    var shape = try Sample.shape(.rounded)
    shape.presetName = nil
    color.apply(to: &shape)
    shape.outline.color?.opacity = 1

    #expect(ColorName(describing: shape) == nil)
  }
}
