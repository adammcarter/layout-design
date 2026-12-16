import CanvasRender
import CoreBehaviour
import Testing

struct CoreTextMeasurerTests {
  private let measurer = CoreTextMeasurer()

  @Test(arguments: [TextRole.title, .subtitle, .frameTitle])
  func `an empty string is zero wide`(role: TextRole) {
    #expect(measurer.size(of: "", role: role).width == 0)
  }

  @Test(arguments: [TextRole.title, .subtitle, .frameTitle])
  func `longer text is wider`(role: TextRole) {
    let short = measurer.size(of: "Orders", role: role)
    let long = measurer.size(of: "Orders and payments", role: role)

    #expect(long.width > short.width)
    #expect(short.width > 0)
  }

  @Test(arguments: [TextRole.title, .subtitle, .frameTitle])
  func `sizes are finite and the same every time`(role: TextRole) {
    let first = measurer.size(of: "Checkout service", role: role)
    let second = measurer.size(of: "Checkout service", role: role)

    #expect(first == second)
    #expect(first.width.isFinite)
    #expect(first.height.isFinite)
    #expect(first.height > 0)
  }
}
