import CoreDiagram
import CorePresets
import DiagramFiles
import Testing

struct DiagramFilePresetsTests {
  static let colors: [ColorName?] = [nil] + ColorName.allCases
  static let badges: [BadgePreset?] = [nil] + BadgePreset.allCases

  @Test(
    arguments: ShapePreset.allCases,
    colors,
  )
  func `a shape's words survive a save`(
    preset: ShapePreset,
    color: ColorName?,
  ) throws {
    for badge in Self.badges {
      var shape = try preset.makeShape(
        id: Sample.identifier("a"),
        title: "Title",
        subtitle: "",
        detail: "",
        container: nil,
      )
      color?.apply(to: &shape)
      badge?.apply(to: &shape)

      let read = try #require(Sample.roundTrip(Sample.diagram(holding: shape)).shapes.first)

      #expect(read == shape)
      #expect(ShapePreset(describing: read) == preset)
      #expect(ColorName(describing: read) == ColorName(describing: shape))
      #expect(BadgePreset(describing: read) == badge)
    }
  }

  @Test(
    arguments: ConnectorPreset.allCases,
    ConnectorEnds.allCases,
  )
  func `a connector's words survive a save`(
    preset: ConnectorPreset,
    ends: ConnectorEnds,
  ) throws {
    for badge in Self.badges {
      var connector = try preset.makeConnector(
        id: Sample.identifier("a--b"),
        from: Sample.identifier("a"),
        to: Sample.identifier("b"),
        label: "Label",
        subtitle: "",
      )
      ends.apply(to: &connector)
      badge?.apply(to: &connector)
      let diagram = try Diagram(
        title: "Two",
        direction: .right,
        shapes: [
          Sample.shape("a", form: .rectangle),
          Sample.shape("b", form: .rectangle),
        ],
        connectors: [connector],
        notes: [],
      )

      let read = try #require(Sample.roundTrip(diagram).connectors.first)

      #expect(read == connector)
      #expect(ConnectorPreset(describing: read) == preset)
      #expect(ConnectorEnds(describing: read) == ends)
      #expect(BadgePreset(describing: read) == badge)
    }
  }
}
