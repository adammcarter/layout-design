import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A change ring in an agent's colour carries its name tab above the item. Drawn only where the
/// drawing marks, as AppKit draws, the ring and its whole tab show as it starts, at each step of
/// its fade, and are cleared whole as it ends: what painting all of the canvas gives.
@MainActor
struct CanvasRingTabDrawingTests {
  typealias ScreenCopy = CanvasPartialDrawingTests.ScreenCopy

  /// Which way the ring reaches the drawing: as an unseen change's ring, or as the ring of a
  /// change playing.
  enum Route: CaseIterable {
    case unseen
    case changing
  }

  private static let box = Rect(x: 0, y: 0, width: 160, height: 60)

  private static func drawing() throws -> AtOnceDrawingView {
    let shape = try SceneShape(
      id: ItemIdentifier(validating: "box"),
      form: .rectangle,
      frame: box,
      cornerRadius: 8,
      fill: DiagramColor(red: 0.9, green: 0.9, blue: 0.9, opacity: 1),
      outline: DiagramStroke(
        color: DiagramColor(red: 0.3, green: 0.3, blue: 0.3, opacity: 1),
        width: 1,
        pattern: .solid,
      ),
      hasBase: true,
      icon: nil,
      texts: [],
      badge: nil,
    )
    let scene = DiagramScene(shapes: [shape], connectors: [], notes: [], bounds: box)
    let drawing = AtOnceDrawingView(scene: scene)
    drawing.appearance = NSAppearance(named: .aqua)
    drawing.setFrameSize(DiagramCanvas.contentSize(of: scene))
    drawing.ringOwners = try [
      ItemIdentifier(validating: "box"): ChangeOwner(
        agent: "agent-1",
        name: "Claude Code",
        color: .purple,
      ),
    ]
    return drawing
  }

  private static func ring(
    _ opacity: Double?,
    by route: Route,
    on drawing: SceneDrawingView,
  ) throws {
    let rings = try opacity.map { opacity in
      try [ItemIdentifier(validating: "box"): opacity]
    } ?? [:]
    switch route {
    case .unseen:
      drawing.unseenRings = rings
    case .changing:
      drawing.changing = ChangingLooks(before: drawing.scene, rings: rings)
    }
  }

  @Test(arguments: Route.allCases, [1.0, 2])
  func `a ring's tab is drawn whole as the ring starts, fades and ends`(
    route: Route,
    scale: Double,
  ) throws {
    let drawing = try Self.drawing()
    let copy = try ScreenCopy(drawing, scale: scale)
    _ = drawing.takeMarked()

    var differing: [Int] = []
    for opacity in [1, 0.6, 0.3, nil] as [Double?] {
      try Self.ring(opacity, by: route, on: drawing)
      copy.catchUp()
      try differing.append(copy.differing(from: ScreenCopy(drawing, scale: scale)))
      if opacity == 1 {
        // The tab's top row, just inside its left end, above the ring round the box at 0, 0.
        let origin = CanvasArea.rect(around: drawing.scene).origin
        let point = CGPoint(x: -origin.x + 4, y: -origin.y - 22.5)
        let pixel = Self.pixel(in: copy.context, at: point, scale: scale)
        #expect(pixel.red > 100 && pixel.blue > 100 && pixel.green < 120, "\(pixel)")
      }
    }

    #expect(!copy.wasWholeMarked)
    #expect(differing == [0, 0, 0, 0])
  }

  private static func pixel(
    in context: CGContext,
    at point: CGPoint,
    scale: Double,
  ) -> Sample {
    guard let data = context.data else {
      return Sample(red: 0, green: 0, blue: 0)
    }

    let bytes = data.assumingMemoryBound(to: UInt8.self)
    let x = Int(point.x * scale)
    let y = Int(point.y * scale)
    let index = y * context.bytesPerRow + x * 4
    return Sample(
      red: Int(bytes[index]),
      green: Int(bytes[index + 1]),
      blue: Int(bytes[index + 2]),
    )
  }

  /// One pixel's colour, each channel from 0 to 255.
  struct Sample {
    let red: Int
    let green: Int
    let blue: Int
  }
}
