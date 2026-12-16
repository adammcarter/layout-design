import CoreDiagram
import CoreGeometry
import CorePresets
import Testing

struct ShapePresetTests {
  @Test(arguments: ShapePreset.allCases)
  func `every preset gives a shape a diagram accepts`(preset: ShapePreset) throws {
    let shape = try Sample.shape(preset)

    let diagram = try Sample.diagram(holding: shape)

    #expect(diagram.shapes.first == shape)
  }

  @Test(
    arguments: ShapePreset.allCases,
    ColorName.allCases,
  )
  func `every preset with any colour and badge is still accepted`(
    preset: ShapePreset,
    color: ColorName,
  ) throws {
    for badge in BadgePreset.allCases {
      var shape = try Sample.shape(preset)
      color.apply(to: &shape)
      badge.apply(to: &shape)

      let diagram = try Sample.diagram(holding: shape)

      #expect(diagram.shapes.first == shape)
    }
  }

  @Test(arguments: ShapePreset.allCases)
  func `a word turns back into its preset`(preset: ShapePreset) throws {
    #expect(try ShapePreset(word: preset.word) == preset)
  }

  @Test(arguments: ["", "Service", " service", "servic", "box", "sync"])
  func `an unknown word is refused carrying the word`(word: String) {
    #expect(throws: PresetError.unknownShapePreset(word)) {
      try ShapePreset(word: word)
    }
  }

  @Test(arguments: ShapePreset.allCases)
  func `a made shape remembers its preset's word`(preset: ShapePreset) throws {
    let shape = try Sample.shape(preset)

    #expect(shape.presetName?.rawValue == preset.word)
    #expect(ShapePreset(describing: shape) == preset)
  }

  @Test(arguments: ShapePreset.allCases)
  func `a made shape has no badge, no position and no size`(preset: ShapePreset) throws {
    let shape = try Sample.shape(preset)

    #expect(shape.badge == nil)
    #expect(!shape.isCrossedOut)
    #expect(shape.position == nil)
    #expect(shape.size == nil)
  }

  @Test(arguments: [ShapePreset.group, .rectangle, .rounded, .ellipse, .diamond, .text])
  func `a group or a plain shape saves no colour`(preset: ShapePreset) throws {
    let shape = try Sample.shape(preset)

    #expect(shape.fill == nil)
    #expect(shape.outline.color == nil)
    #expect(shape.outline.width == 1)
  }

  @Test(
    arguments: [
      ShapePreset.person, .client, .service, .datastore, .queue, .external, .component,
    ],
  )
  func `a kind saves its own fill and outline colour`(preset: ShapePreset) throws {
    let shape = try Sample.shape(preset)

    #expect(shape.fill != nil)
    #expect(shape.outline.color != nil)
  }

  @Test(arguments: ShapePreset.allCases)
  func `a restyled shape keeps its kind but reports no colour`(preset: ShapePreset) throws {
    var shape = try Sample.shape(preset)
    shape.fill = DiagramColor(red: 0.5, green: 0.25, blue: 0.1, opacity: 0.3)
    shape.outline.color = DiagramColor(red: 0.1, green: 0.2, blue: 0.75, opacity: 0.4)

    #expect(ShapePreset(describing: shape) == preset)
    #expect(ColorName(describing: shape) == nil)
  }

  @Test(
    arguments: ShapePreset.allCases,
    ShapePreset.allCases,
  )
  func `apply rewrites the look and keeps everything else`(
    original: ShapePreset,
    preset: ShapePreset,
  ) throws {
    var shape = try Sample.shape(original, container: "frame")
    BadgePreset.removed.apply(to: &shape)
    shape.position = DiagramPosition(
      point: Point(x: 12, y: -8),
      isPlacedByPerson: true,
    )
    shape.size = Size(
      width: 160,
      height: 90,
    )
    let before = shape

    preset.apply(to: &shape)

    let fresh = try Sample.shape(preset, container: "frame")
    #expect(shape.id == before.id)
    #expect(shape.title == before.title)
    #expect(shape.subtitle == before.subtitle)
    #expect(shape.detail == before.detail)
    #expect(shape.container == before.container)
    #expect(shape.position == before.position)
    #expect(shape.size == before.size)
    #expect(shape.badge == before.badge)
    #expect(shape.isCrossedOut == before.isCrossedOut)
    #expect(shape.form == fresh.form)
    #expect(shape.cornerRadius == fresh.cornerRadius)
    #expect(shape.icon == fresh.icon)
    #expect(shape.fill == fresh.fill)
    #expect(shape.outline == fresh.outline)
    #expect(ShapePreset(describing: shape) == preset)
  }

  @Test
  func `a shape with no remembered name describes as nothing`() throws {
    var shape = try Sample.shape(.service)
    shape.presetName = nil

    #expect(ShapePreset(describing: shape) == nil)
  }

  @Test(arguments: ["not-a-preset", "sync", "red"])
  func `a remembered name outside the list describes as nothing`(name: String) throws {
    var shape = try Sample.shape(.service)
    shape.presetName = try PresetName(validating: name)

    #expect(ShapePreset(describing: shape) == nil)
  }
}
