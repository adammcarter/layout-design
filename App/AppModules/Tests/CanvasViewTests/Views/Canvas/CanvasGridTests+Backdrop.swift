import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// The grid's backdrop: a view of the scroll view's own behind the clip view, never inside the
/// document, there only while a grid shows, marked whole for drawing whenever what it shows could
/// change, and in step with the drawing's dots at every zoom and inset.
extension CanvasGridTests {
  /// Something that could change what the backdrop shows.
  enum BackdropChange: CaseIterable, Sendable {
    case pan
    case zoom
    case resize
    case inset
    case areaOrigin
    case gridShown
    case gridChanged
    case appearance
    case backingScale
  }

  /// A copy of what the screen holds of the backdrop: painted whole once, then only where the
  /// backdrop is marked.
  @MainActor
  final class BackdropCopy {
    let view: MarkRecordingBackdrop
    let context: CGContext

    init(_ view: MarkRecordingBackdrop) throws {
      self.view = view
      let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
      context = try #require(CGContext(
        data: nil,
        width: Int(view.bounds.width * 2),
        height: Int(view.bounds.height * 2),
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
      ))
      context.translateBy(x: 0, y: Double(context.height))
      context.scaleBy(x: 2, y: -2)
      paint(view.bounds)
    }

    private func paint(_ rect: CGRect) {
      context.saveGState()
      context.clip(to: rect)
      view.paint(in: context, rect: rect)
      context.restoreGState()
    }

    /// Paints what the backdrop has marked since last asked: the whole of it, or its rectangles.
    func catchUp() {
      let marked = view.takeMarked()
      if marked.isWhole {
        paint(view.bounds)
      } else {
        for rect in marked.rects {
          paint(rect)
        }
      }
    }

    /// How many samples of the two copies differ by more than a level.
    func differing(from other: BackdropCopy) -> Int {
      guard let one = context.data, let two = other.context.data else {
        return -1
      }

      let count = min(
        context.bytesPerRow * context.height,
        other.context.bytesPerRow * other.context.height,
      )
      let first = one.assumingMemoryBound(to: UInt8.self)
      let second = two.assumingMemoryBound(to: UInt8.self)
      var differing = 0
      for index in 0 ..< count where abs(Int(first[index]) - Int(second[index])) > 1 {
        differing += 1
      }
      return differing
    }
  }

  /// Makes the change to the stage's canvas.
  static func make(
    _ change: BackdropChange,
    on stage: Stage,
  ) throws {
    let view = stage.view
    let clip = view.contentView
    switch change {
    case .pan:
      clip.scroll(to: NSPoint(x: clip.bounds.minX + 137, y: clip.bounds.minY + 61))
    case .zoom:
      view.magnification = 0.5
    case .resize:
      view.setFrameSize(CGSize(width: 700, height: 450))
      view.layoutSubtreeIfNeeded()
    case .inset:
      view.contentInsets = NSEdgeInsets(top: 30, left: 0, bottom: 0, right: 0)
    case .areaOrigin:
      view.drawing.scene = try scene([
        shape("a", Rect(x: 0, y: 0, width: 120, height: 60)),
        shape("b", Rect(x: -210, y: -190, width: 40, height: 40)),
      ])
    case .gridShown:
      view.grid = nil
      _ = (view.backdrop as? MarkRecordingBackdrop)?.takeMarked()
      view.grid = .standard
    case .gridChanged:
      view.grid = CanvasGrid(step: 40)
    case .appearance:
      let isDark = view.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
      view.appearance = NSAppearance(named: isDark ? .aqua : .darkAqua)
    case .backingScale:
      stage.window.scale = 1
      view.backdrop.viewDidChangeBackingProperties()
    }
  }

  @Test
  func `the backdrop lies behind the clip view over the whole scroll view, outside the document`(
  ) throws {
    let stage = try Stage(Self.small(), grid: .standard, topInset: 52)
    let view = stage.view

    for change in [BackdropChange.pan, .zoom, .resize, .inset] {
      try Self.make(change, on: stage)
      #expect(view.subviews.first === view.backdrop, "\(change)")
      #expect(view.backdrop.frame == view.bounds, "\(change)")
      #expect(!view.backdrop.isDescendant(of: view.contentView), "\(change)")
      #expect(!view.drawsBackground, "\(change)")
    }
    #expect(view.backdrop.hitTest(CGPoint(x: 400, y: 300)) == nil)
    #expect(view.drawing.subviews.count == 3)
  }

  @Test(arguments: [false, true])
  func `with the grid off the scroll view holds no backdrop and draws its own background`(
    wasShown: Bool,
  ) throws {
    let never = try Stage(Self.small(), grid: nil)
    let stage = try Stage(Self.small(), grid: wasShown ? .standard : nil)

    stage.view.grid = nil

    #expect(stage.view.backdrop.superview == nil)
    #expect(stage.view.drawsBackground)
    #expect(stage.view.contentView.drawsBackground)
    #expect(stage.view.subviews.count == never.view.subviews.count)
    #expect(stage.view.drawing.subviews.count == never.view.drawing.subviews.count)
  }

  @Test(arguments: BackdropChange.allCases)
  func `a change that could move what the backdrop shows marks the whole of it for drawing`(
    change: BackdropChange,
  ) throws {
    let backdrop = MarkRecordingBackdrop()
    let stage = try Stage(Self.small(), grid: .standard, backdrop: backdrop)
    _ = backdrop.takeMarked()

    try Self.make(change, on: stage)

    #expect(backdrop.takeMarked().isWhole)
  }

  @Test(arguments: [BackdropChange.pan, .zoom, .areaOrigin, .appearance])
  func `drawn only where marked, the backdrop is what drawing it afresh gives`(
    change: BackdropChange,
  ) throws {
    let backdrop = MarkRecordingBackdrop()
    let stage = try Stage(Self.small(), grid: .standard, backdrop: backdrop)
    let copy = try BackdropCopy(backdrop)
    _ = backdrop.takeMarked()

    try Self.make(change, on: stage)
    copy.catchUp()

    #expect(try copy.differing(from: BackdropCopy(backdrop)) == 0)
  }

  @Test(arguments: [0.1, 0.25, 0.5, 1, 4] as [CGFloat], [0.0, 52])
  func `dots run on in step across the drawing's edge at every zoom and inset`(
    zoom: CGFloat,
    topInset: Double,
  ) throws {
    let stage = try Stage(Self.small(), grid: .standard, topInset: topInset)
    // The drawing's top-left corner in the middle of the window: three quarters of it room.
    stage.view.setMagnification(zoom, centeredAt: .zero)
    stage.view.layoutSubtreeIfNeeded()
    let picture = try stage.picture()
    let spacing = CanvasGrid.standard.spacing(atZoom: Double(zoom))
    let drawing = stage.view.drawing
    let shown = stage.view.bounds.insetBy(dx: 4, dy: 4)
    let corners = [CGPoint(x: shown.minX, y: shown.minY), CGPoint(x: shown.maxX, y: shown.maxY)]
      .map { corner in
        CanvasArea.scenePoint(at: drawing.convert(corner, from: stage.view), in: drawing.scene)
      }
    let first = Point(x: min(corners[0].x, corners[1].x), y: min(corners[0].y, corners[1].y))
    let last = Point(x: max(corners[0].x, corners[1].x), y: max(corners[0].y, corners[1].y))
    let box = { (point: Point) in
      point.x >= 0 && point.x <= 120 && point.y >= 0 && point.y <= 60
    }

    var missing: [Point] = []
    var stray: [Point] = []
    var inside = 0
    var outside = 0
    let step = { (value: Double) in
      (value / spacing).rounded(.up) * spacing
    }
    for y in stride(from: step(first.y), through: last.y - spacing, by: spacing) {
      for x in stride(from: step(first.x), through: last.x - spacing, by: spacing) {
        let dot = Point(x: x, y: y)
        if !box(dot) {
          let inDrawing = x >= -40 && x <= 160 && y >= -40 && y <= 100
          inside += inDrawing ? 1 : 0
          outside += inDrawing ? 0 : 1
          if try !stage.showsDot(at: dot, in: picture) {
            missing.append(dot)
          }
        }
        let between = Point(x: x + spacing / 2, y: y + spacing / 2)
        if !box(between), try stage.contrast(at: between, in: picture) >= 10 {
          stray.append(between)
        }
      }
    }

    #expect(inside > 0 && outside > 0, "\(inside) inside, \(outside) outside")
    #expect(missing.isEmpty, "\(missing.count) missing: \(missing.prefix(3))")
    #expect(stray.isEmpty, "\(stray.count) stray: \(stray.prefix(3))")
  }
}
