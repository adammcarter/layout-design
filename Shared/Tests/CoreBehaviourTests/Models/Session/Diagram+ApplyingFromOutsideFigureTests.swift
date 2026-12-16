import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A figure added or kept by a change from outside lands once and then stays.
struct DiagramApplyingFromOutsideFigureTests {
  @Test
  func `a figure added from outside is saved where it lands, not placed by a person`() throws {
    let diagram = try FigureSample.diagram()

    let result = try diagram.applyingFromOutside(
      [.addFigure(FigureSample.figure("h", title: "New"))],
      measurer: FixedWidthMeasurer(),
    )

    let landed = try FigureSample.card(of: "h", in: DragSample.scene(of: result))
    #expect(try FigureSample.stored("h", in: result).position == DiagramPosition(
      point: landed.origin,
      isPlacedByPerson: false,
    ))
    #expect(landed.origin == Point(x: 0, y: 424))
  }

  @Test
  func `a second change from outside moves no figure`() throws {
    let first = try FigureSample.diagram().applyingFromOutside(
      [.addFigure(FigureSample.figure("h"))],
      measurer: FixedWidthMeasurer(),
    )

    let second = try first.applyingFromOutside(
      [.addShape(Sample.shape("tall", size: Size(width: 100, height: 900)))],
      measurer: FixedWidthMeasurer(),
    )

    #expect(second.figures == first.figures)
    #expect(DragSample.scene(of: second).figures == DragSample.scene(of: first).figures)
  }

  @Test
  func `a figure with no place is held where it was drawn by a change that adds nothing`(
  ) throws {
    let diagram = try FigureSample.diagram(extra: [FigureSample.figure("h")])
    let drawn = try FigureSample.card(of: "h", in: DragSample.scene(of: diagram)).origin

    let result = try diagram.applyingFromOutside(
      [.changeShape(Sample.box("a", x: 0, y: 600))],
      measurer: FixedWidthMeasurer(),
    )

    #expect(try FigureSample.stored("h", in: result).position == DiagramPosition(
      point: drawn,
      isPlacedByPerson: false,
    ))
  }

  @Test
  func `a draft of only figures into an empty diagram saves every one where it lands`() throws {
    let empty = Diagram(title: "Empty", direction: .down)

    let result = try empty.applyingFromOutside(
      [.addFigure(FigureSample.figure("f")), .addFigure(FigureSample.figure("g"))],
      measurer: FixedWidthMeasurer(),
    )

    let scene = DragSample.scene(of: result)
    for name in ["f", "g"] {
      let card = try FigureSample.card(of: name, in: scene)
      #expect(try FigureSample.stored(name, in: result).position?.point == card.origin)
    }
    #expect(try FigureSample.card(of: "f", in: scene) != FigureSample.card(of: "g", in: scene))
  }

  @Test
  func `boxes added after a figure into an empty diagram are saved clear of its card`() throws {
    let withFigure = try Diagram(title: "Empty", direction: .down).applyingFromOutside(
      [.addFigure(FigureSample.figure("f"))],
      measurer: FixedWidthMeasurer(),
    )
    let card = try FigureSample.card(of: "f", in: DragSample.scene(of: withFigure))

    let result = try withFigure.applyingFromOutside(
      [
        .addShape(Sample.shape("a")),
        .addShape(Sample.shape("b")),
        .addShape(Sample.shape("c")),
        .addConnector(Sample.connector("a--b", from: "a", to: "b", label: "calls")),
        .addConnector(Sample.connector("b--c", from: "b", to: "c", label: "reads")),
      ],
      measurer: FixedWidthMeasurer(),
    )

    let scene = DragSample.scene(of: result)
    #expect(try FigureSample.card(of: "f", in: scene) == card)
    for shape in result.shapes {
      let frame = try DragSample.frame(of: shape.id.rawValue, in: scene)
      #expect(try #require(shape.position).point == frame.origin)
      #expect(frame.minY >= card.maxY + 40, "\(frame) by \(card)")
    }
    for label in scene.connectors.compactMap(\.label?.frame) {
      #expect(label.minY >= card.maxY, "\(label) by \(card)")
    }

    let again = try result.applyingFromOutside([], measurer: FixedWidthMeasurer())
    #expect(again == result)
    #expect(DragSample.scene(of: again) == scene)
  }
}
