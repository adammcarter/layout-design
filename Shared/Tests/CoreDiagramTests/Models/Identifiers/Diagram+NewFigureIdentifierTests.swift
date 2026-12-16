import CoreDiagram
import Testing

struct DiagramNewFigureIdentifierTests {
  private static let empty = Diagram(
    title: "Empty",
    direction: .down,
  )

  @Test(
    arguments: [
      ("Checkout flow", "checkout-flow"),
      ("  Login: steps! ", "login-steps"),
      ("2FA", "2fa"),
    ],
  )
  func `a titled figure's id is the slug of its title`(
    title: String,
    expected: String,
  ) {
    #expect(Self.empty.newFigureIdentifier(titled: title, fallback: "sketch").rawValue == expected)
  }

  @Test(arguments: ["", "  ", "日本語", "?!"])
  func `a figure with no usable title gets the fallback numbered from 1`(title: String) {
    #expect(Self.empty.newFigureIdentifier(titled: title, fallback: "sketch")
      .rawValue == "sketch-1")
  }

  @Test
  func `a taken titled id gets the first free number from 2`() throws {
    let diagram = try FigureSample.diagram(figures: [FigureSample.figure("checkout-flow")])

    let identifier = diagram.newFigureIdentifier(titled: "Checkout flow", fallback: "sketch")

    #expect(identifier.rawValue == "checkout-flow-2")
  }

  @Test(
    arguments: [
      ([], "sketch-1"),
      (["sketch-1"], "sketch-2"),
      (["sketch-1", "sketch-3"], "sketch-2"),
      (["sketch-1", "sketch-2"], "sketch-3"),
    ],
  )
  func `a taken fallback id gets the next free number`(
    taken: [String],
    expected: String,
  ) throws {
    let diagram = try FigureSample.diagram(figures: taken.map { name in
      try FigureSample.figure(name)
    })

    #expect(diagram.newFigureIdentifier(titled: "", fallback: "sketch").rawValue == expected)
  }

  @Test(arguments: ["db", "system", "note-1"])
  func `an id taken by a shape or note is not free`(taken: String) throws {
    let diagram = try FigureSample.diagram()

    let identifier = diagram.newFigureIdentifier(titled: taken, fallback: "sketch")

    #expect(identifier.rawValue == taken + "-2")
  }

  @Test
  func `a fallback id taken by another sort of item is not free`() throws {
    let diagram = try Sample.diagram(
      shapes: [Sample.shape("sketch-1")],
      notes: [Sample.note("sketch-2")],
    )

    #expect(diagram.newFigureIdentifier(titled: "", fallback: "sketch").rawValue == "sketch-3")
  }

  @Test
  func `the other id makers skip ids that figures hold`() throws {
    let diagram = try FigureSample.diagram(
      figures: [FigureSample.figure("orders"), FigureSample.figure("note-4")],
    )

    #expect(diagram.newShapeIdentifier(titled: "Orders").rawValue == "orders-2")
    #expect(diagram.newNoteIdentifier().rawValue == "note-5")
  }

  @Test(
    arguments: [
      ("Sketch Pad", "sketch-pad-1"),
      ("", "figure-1"),
      ("!!", "figure-1"),
      (String(repeating: "f", count: 60), String(repeating: "f", count: 46) + "-1"),
    ],
  )
  func `the fallback is made a slug, with figure when nothing is usable, and cut to fit`(
    fallback: String,
    expected: String,
  ) {
    let identifier = Self.empty.newFigureIdentifier(titled: "", fallback: fallback)

    #expect(identifier.rawValue == expected)
  }
}
