import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// Two agents on one box, the first leaving: half way, the staying agent's tab, gliding into the
/// first one's place, shows only its own colour and its white name, nothing of the leaving one.
struct ScenePainterFlagsOrderTests {
  @Test
  func `the tab that stays is painted over the tab that fades`() throws {
    let blue = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)
    let red = CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)
    let box = try ItemIdentifier(validating: "box")
    let shape = try SceneSample.shape(
      "box",
      frame: Rect(x: 20, y: 40, width: 200, height: 60),
      fill: SceneSample.clear,
      hasBase: false,
    )
    let scene = SceneSample.scene([shape])
    let leaving = AgentFlag(agent: "agent-1", name: "Claude Code", color: .purple, items: [box])
    let staying = AgentFlag(agent: "agent-2", name: "Claude Code 2", color: .orange, items: [box])
    var motion = FlagMotion()
    motion.retarget(
      from: [leaving, staying],
      to: [staying],
      scene: scene,
      zoom: 1,
      isReduced: false,
    )
    motion.pass(FlagMotion.travelTime / 2)
    let tab = try #require(
      motion.drawn(toward: [staying], scene: scene, zoom: 1)
        .first { $0.agent == "agent-2" }?.lines.compactMap(\.tab).first,
    )

    var bitmap = Bitmap(width: 320, height: 200)
    try bitmap.drawFlipped { context in
      ScenePainter(appearance: .light).paintCanvas(
        scene,
        in: context,
        flags: [staying],
        flagMotion: motion,
        flagColors: [.purple: blue, .orange: red],
      )
    }

    // The canvas area starts 40 points before the box's scene's bounds.
    let origin = CanvasArea.rect(around: scene).origin
    let inside = tab.frame.offsetBy(dx: -origin.x, dy: -origin.y).insetBy(dx: 1, dy: 1)
    var blueish = 0
    for y in Int(inside.minY.rounded(.up)) ..< Int(inside.maxY) {
      for x in Int(inside.minX.rounded(.up)) ..< Int(inside.maxX) {
        let pixel = bitmap.pixel(x: x, y: y)
        if pixel.blue > pixel.green + 8 {
          blueish += 1
        }
      }
    }
    #expect(blueish == 0)
  }
}
