import CoreBehaviour
import CoreDiagram
import CoreGraphics
import CorePresets
import Testing
@testable import AppUI
@testable import CanvasRender

/// A kind's icon colour for the "Add a Box" popover is the one the canvas draws its icon in.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct InsertItemIconColorTests {
  nonisolated static let kinds: [ShapePreset] = [
    .person,
    .client,
    .service,
    .datastore,
    .queue,
    .external,
    .component,
  ]

  nonisolated static let appearances: [CanvasAppearance] = [.light, .dark]

  /// The colour the painter draws the preset's icon in: the icon's own colour in the scene,
  /// or the palette's icon colour when it has none.
  static func drawn(
    _ preset: ShapePreset,
    in appearance: CanvasAppearance,
  ) throws -> CGColor {
    let shape = try preset.makeShape(
      id: ItemIdentifier(validating: "x"),
      title: "Name",
      subtitle: "",
      detail: "",
      container: nil,
    )
    let diagram = try Diagram(
      title: "",
      direction: .down,
      shapes: [shape],
      connectors: [],
      notes: [],
    )
    let scene = DiagramScene(diagram: diagram, measurer: CoreTextMeasurer())
    let icon = try #require(scene.shapes.first?.icon)
    return icon.color?.cgColor ?? CanvasPalette(appearance: appearance).icon
  }

  @Test(arguments: kinds, appearances)
  func `a kind's colour is the one the painter draws its icon in`(
    preset: ShapePreset,
    appearance: CanvasAppearance,
  ) throws {
    #expect(try InsertItem.box(preset).iconColor(in: appearance) == Self.drawn(
      preset,
      in: appearance,
    ))
  }

  @Test(arguments: appearances)
  func `a group, a plain shape, a text, a note and Connect have none`(
    appearance: CanvasAppearance,
  ) {
    let others = [InsertItem.box(.group), .text, .note, .connect] + InsertItem.shapes
    for item in others {
      #expect(item.iconColor(in: appearance) == nil, "\(item)")
    }
  }
}
