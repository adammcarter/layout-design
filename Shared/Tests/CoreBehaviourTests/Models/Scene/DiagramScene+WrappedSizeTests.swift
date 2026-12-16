import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// An unsized shape whose title is wider than the room it has: the width its form must give
/// it, the width it had when a title widened its box, and the height it has with a title on
/// one line.
struct WrapCase: Sendable, CustomTestStringConvertible {
  let testDescription: String
  let form: ShapeForm
  let title: String
  let subtitle: String
  let icon: DiagramIcon?
  let width: Double
  let widenedWidth: Double
  let oneLineHeight: Double
}

struct DiagramSceneWrappedSizeTests {
  /// The widest a title is drawn on one line before it wraps.
  static let wrapWidth = 136.0

  /// The widest a rectangle's title is drawn beside an icon before it wraps.
  static let iconWrapWidth = wrapWidth - 22 - 10

  static let wrapCases: [WrapCase] = [
    WrapCase(
      testDescription: "a rectangle wraps a title past the wrap width, as wide as the wrap width",
      form: .rectangle,
      title: Sample.text(count: 30),
      subtitle: "",
      icon: nil,
      width: 12 + wrapWidth + 12,
      widenedWidth: 12 + 210 + 12,
      oneLineHeight: 44,
    ),
    WrapCase(
      testDescription: "a rectangle with an icon wraps its title instead of widening",
      form: .rectangle,
      title: Sample.text(count: 30),
      subtitle: "",
      icon: .cloud,
      width: 12 + 22 + 10 + iconWrapWidth + 12,
      widenedWidth: 12 + 22 + 10 + 210 + 12,
      oneLineHeight: 44,
    ),
    WrapCase(
      testDescription: "a long rectangle wraps instead of growing to the maximum width",
      form: .rectangle,
      title: Sample.text(count: 60),
      subtitle: "",
      icon: .cloud,
      width: 12 + 22 + 10 + iconWrapWidth + 12,
      widenedWidth: 320,
      oneLineHeight: 44,
    ),
    WrapCase(
      testDescription: "a title one character past the room beside an icon wraps, no wider",
      form: .rectangle,
      title: Sample.text(count: 15),
      subtitle: "",
      icon: .cloud,
      width: 12 + 22 + 10 + iconWrapWidth + 12,
      widenedWidth: 12 + 22 + 10 + 105 + 12,
      oneLineHeight: 44,
    ),
    WrapCase(
      testDescription: "a title one character past the wrap width wraps",
      form: .rectangle,
      title: Sample.text(count: 20),
      subtitle: "",
      icon: nil,
      width: 12 + wrapWidth + 12,
      widenedWidth: 12 + 140 + 12,
      oneLineHeight: 44,
    ),
    WrapCase(
      testDescription: "a rectangle with a subtitle wraps its title",
      form: .rectangle,
      title: Sample.text(count: 40),
      subtitle: "de",
      icon: nil,
      width: 12 + wrapWidth + 12,
      widenedWidth: 12 + 280 + 12,
      oneLineHeight: 60,
    ),
    WrapCase(
      testDescription: "a long ellipse wraps at the wrap width",
      form: .ellipse,
      title: Sample.text(count: 40),
      subtitle: "",
      icon: nil,
      width: wrapWidth * 1.42 + 24,
      widenedWidth: 320,
      oneLineHeight: 64,
    ),
    WrapCase(
      testDescription: "a long diamond wraps at the wrap width",
      form: .diamond,
      title: Sample.text(count: 30),
      subtitle: "",
      icon: nil,
      width: wrapWidth * 2 + 24,
      widenedWidth: 360,
      oneLineHeight: 88,
    ),
  ]

  @Test(arguments: wrapCases)
  func `an unsized shape whose title wraps is taller, never wider`(wrapCase: WrapCase) throws {
    let shape = try Sample.shape(
      "a",
      form: wrapCase.form,
      title: wrapCase.title,
      subtitle: wrapCase.subtitle,
      icon: wrapCase.icon,
      at: Point(x: 30, y: -20),
    )

    let scene = try Sample.sceneShape(shape)

    #expect(scene.frame.origin == Point(x: 30, y: -20))
    #expect(scene.frame.size.width == wrapCase.width)
    #expect(scene.frame.size.width < wrapCase.widenedWidth)
    #expect(scene.frame.size.height > wrapCase.oneLineHeight)
    #expect(scene.texts.filter { $0.role == .title }.count == 2)
  }

  @Test(arguments: [20, 40])
  func `a title of nothing but spaces wider than the wrap width is one empty line`(
    count: Int,
  ) throws {
    let spaces = String(repeating: " ", count: count)
    let shape = try Sample.shape("a", title: spaces, subtitle: "de", at: Point(x: 30, y: -20))
    let oneLine = try Sample.shape("a", title: "ab", subtitle: "de", at: Point(x: 30, y: -20))

    let scene = try Sample.sceneShape(shape)

    let expected = try Sample.sceneShape(oneLine)
    #expect(!scene.texts.contains { $0.role == .title })
    #expect(scene.texts.map(\.frame.minY) == expected.texts.filter { $0.role == .subtitle }
      .map(\.frame.minY))
    #expect(scene.texts.allSatisfy { $0.frame.size.height >= 0 })
    #expect(scene.frame.size == Size(width: 12 + Self.wrapWidth + 12, height: 60))
  }

  @Test(arguments: [20, 40])
  func `a box titled with nothing but spaces is one line high`(count: Int) throws {
    let shape = try Sample.shape(
      "a",
      title: String(repeating: " ", count: count),
      at: Point(x: 30, y: -20),
    )

    let scene = try Sample.sceneShape(shape)

    #expect(scene.texts.isEmpty)
    #expect(scene.frame.size == Size(width: 12 + Self.wrapWidth + 12, height: 44))
  }
}
