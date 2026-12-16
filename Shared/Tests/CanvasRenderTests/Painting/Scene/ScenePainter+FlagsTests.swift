import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// What the canvas paints for agents: a flag's line and tab in its colour, and a change ring in
/// its owner's colour, or grey with no owner.
struct ScenePainterFlagsTests {
  private static let blue = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)
  private static let colors: [AgentFlag.Color: CGColor] = [.purple: blue]
  private static let owner = ChangeOwner(agent: "agent-1", name: "Claude Code", color: .purple)

  /// A clear 100 by 40 box at (20, 20): the canvas area starts 40 points before it, so the
  /// change ring's line runs down the bitmap's column 33 and the tab covers (35, 25).
  private static func painted(
    flags: [AgentFlag] = [],
    rings: [ItemIdentifier: Double] = [:],
    owners: [ItemIdentifier: ChangeOwner] = [:],
  ) throws -> Bitmap {
    let shape = try SceneSample.shape(
      "box",
      frame: Rect(x: 20, y: 20, width: 100, height: 40),
      fill: SceneSample.clear,
      hasBase: false,
    )
    var bitmap = Bitmap(width: 200, height: 150)
    try bitmap.drawFlipped { context in
      ScenePainter(appearance: .light).paintCanvas(
        SceneSample.scene([shape]),
        in: context,
        rings: rings,
        ringOwners: owners,
        flags: flags,
        flagColors: colors,
      )
    }
    return bitmap
  }

  private static func box() throws -> ItemIdentifier {
    try ItemIdentifier(validating: "box")
  }

  @Test
  func `a flag paints its line and its tab in its colour`() throws {
    let flag = try AgentFlag(agent: "agent-1", name: "C", color: .purple, items: [Self.box()])

    let bitmap = try Self.painted(flags: [flag])

    #expect(bitmap.pixel(x: 33, y: 60).isClose(to: Pixel(Self.blue), allowance: 8))
    #expect(bitmap.pixel(x: 35, y: 25).isClose(to: Pixel(Self.blue), allowance: 8))
  }

  @Test
  func `a change ring with an owner is painted in its colour with its tab, and grey without`(
  ) throws {
    let owned = try Self.painted(rings: [Self.box(): 1], owners: [Self.box(): Self.owner])
    let grey = try Self.painted(rings: [Self.box(): 1])

    #expect(owned.pixel(x: 33, y: 60).isClose(to: Pixel(Self.blue), allowance: 8))
    #expect(owned.pixel(x: 35, y: 25).isClose(to: Pixel(Self.blue), allowance: 8))
    #expect(!grey.pixel(x: 33, y: 60).isClose(to: Pixel(Self.blue), allowance: 60))
    #expect(!grey.pixel(x: 35, y: 25).isClose(to: Pixel(Self.blue), allowance: 60))
  }

  @Test
  func `no change ring is painted under a flag`() throws {
    let flag = try AgentFlag(agent: "agent-1", name: "C", color: .purple, items: [Self.box()])
    let flagged = try Self.painted(flags: [flag], rings: [Self.box(): 1])
    let alone = try Self.painted(flags: [flag])

    #expect(flagged.bytes == alone.bytes)
  }
}
