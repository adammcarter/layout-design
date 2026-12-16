import AppKit
import CoreDiagram
import CoreGeometry
import MermaidRender
import SwiftUI
import Testing
@testable import AppUI
@testable import CanvasRender
@testable import CanvasView

/// A document window's figures: their pictures reach the canvas, asked for in the window's own
/// appearance, each drawn one kept across passes and changing nothing in the document, and a
/// figure a change from outside adds is revealed and arrives as a box does.
@MainActor
struct DiagramWindowFiguresTests {
  /// A window of the document's diagram whose pictures come from the model, hosted in a window
  /// that is never shown.
  private static func hosting(
    _ diagram: Diagram,
    pictures: FigurePictures,
    appearance: NSAppearance? = nil,
  ) -> (NSWindow, NSHostingView<DiagramWindow>) {
    let host = NSHostingView(rootView: DiagramWindow(
      document: DiagramDocument(diagram: diagram),
      isEditable: true,
      pictures: pictures,
    ))
    let window = NSWindow(
      contentRect: CGRect(x: 0, y: 0, width: 800, height: 600),
      styleMask: [.titled],
      backing: .buffered,
      defer: true,
    )
    window.isReleasedWhenClosed = false
    window.appearance = appearance
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    return (window, host)
  }

  @Test
  func `a window turned dark asks for its pictures in dark, and no longer in light`() throws {
    let pictures = FigurePictures(renderer: MockMermaidRendering())
    let figure = try MermaidSample.figure("fig")
    let inFile = try DropStage.diagram(placed: true).applying([.addFigure(figure)])
    let (window, host) = Self.hosting(
      inFile,
      pictures: pictures,
      appearance: NSAppearance(named: .aqua),
    )

    window.appearance = NSAppearance(named: .darkAqua)
    host.layoutSubtreeIfNeeded()

    #expect(pictures.renderingKeys == [FigurePictureKey(source: figure.source, appearance: .dark)])
    window.close()
  }

  @Test(arguments: [NSAppearance.Name.aqua, .darkAqua])
  func `a window asks for its pictures in its own appearance, the canvas's`(
    name: NSAppearance.Name,
  ) throws {
    let pictures = FigurePictures(renderer: MockMermaidRendering())
    let figure = try MermaidSample.figure("fig")
    let inFile = try DropStage.diagram(placed: true).applying([.addFigure(figure)])

    let (window, host) = Self.hosting(
      inFile,
      pictures: pictures,
      appearance: NSAppearance(named: name),
    )

    let canvas = try #require(DiagramWindowTests.canvas(in: host))
    let wanted: MermaidAppearance = canvas.drawing.canvasAppearance == .dark ? .dark : .light
    #expect(wanted == (name == .darkAqua ? .dark : .light))
    #expect(pictures.renderingKeys == [FigurePictureKey(source: figure.source, appearance: wanted)])
    window.close()
  }

  @Test
  func `the canvas is handed the window's pictures, a drawn one kept across other passes`(
  ) async throws {
    let renderer = MockMermaidRendering()
    let pictures = FigurePictures(renderer: renderer)
    let figure = try MermaidSample.figure("fig")
    let inFile = try DropStage.diagram(placed: true).applying([.addFigure(figure)])
    let (window, host) = Self.hosting(inFile, pictures: pictures)
    let canvas = try #require(DiagramWindowTests.canvas(in: host))
    let ask = try #require(pictures.renderingKeys.first)
    let render = try #require(pictures.rendering(ask.source, appearance: ask.appearance))
    #expect(canvas.drawing.pictures[figure.id] == .pending)

    let drawn = try MermaidSample.picture()
    renderer.answer(ask.source, appearance: ask.appearance, with: .success(drawn))
    await render.value
    host.layoutSubtreeIfNeeded()
    let first = try #require(canvas.drawing.pictures[figure.id])
    #expect(canvas.drawing.pictures == pictures.pictures)
    let live = try DiagramWindowTests.live(in: host)
    #expect(live.diagram == inFile)
    #expect(live.document?.diagram == inFile)
    #expect(live.history.undoNames.isEmpty)
    #expect(live.undoManager?.canUndo != true)
    try ArrangeStage.select(["a"], in: live)
    host.layoutSubtreeIfNeeded()

    #expect(canvas.scene.shapes.contains { $0.isSelected })
    let kept = try #require(canvas.drawing.pictures[figure.id])
    #expect(try FigurePicturesTests.isSamePage(first, kept))
    window.close()
  }

  /// The diagram of `DropStage.diagram(placed:)` with a figure placed far to the right, and that
  /// figure.
  private static func addingFigure(to inFile: Diagram) throws -> (Diagram, DiagramFigure) {
    let figure = try MermaidSample.figure("fig", at: Point(x: 2000, y: 0))
    return try (inFile.applying([.addFigure(figure)]), figure)
  }

  @Test
  func `a reload adding a figure out of view holds it back while the canvas glides to it`(
  ) throws {
    let inFile = try DropStage.diagram(placed: true)
    let pictures = FigurePictures(renderer: MockMermaidRendering())
    let (window, host) = Self.hosting(inFile, pictures: pictures)
    let canvas = try #require(DiagramWindowTests.canvas(in: host))
    canvas.prefersLessMotion = {
      false
    }
    canvas.glidePlayer = { _, _ in
      // The glide is never played, so what it holds back stays held.
    }
    let (changed, figure) = try Self.addingFigure(to: inFile)

    host.rootView = DiagramWindow(
      document: DiagramDocument(diagram: changed),
      isEditable: true,
      pictures: pictures,
    )
    host.layoutSubtreeIfNeeded()
    host.layoutSubtreeIfNeeded()

    #expect(canvas.drawing.looks[figure.id]?.opacity == 0)
    #expect(pictures.renderingKeys.map(\.source) == [figure.source])
    window.close()
  }

  @Test
  func `with less motion a reload adding a figure out of view shows it at once, in view`(
  ) throws {
    let inFile = try DropStage.diagram(placed: true)
    let pictures = FigurePictures(renderer: MockMermaidRendering())
    let (window, host) = Self.hosting(inFile, pictures: pictures)
    let canvas = try #require(DiagramWindowTests.canvas(in: host))
    canvas.prefersLessMotion = {
      true
    }
    let (changed, figure) = try Self.addingFigure(to: inFile)

    host.rootView = DiagramWindow(
      document: DiagramDocument(diagram: changed),
      isEditable: true,
      pictures: pictures,
    )
    host.layoutSubtreeIfNeeded()
    host.layoutSubtreeIfNeeded()

    let card = try #require(canvas.scene.figures.first { $0.id == figure.id }).frame
    let area = canvas.visibleArea
    #expect(card.minX >= area.minX && card.maxX <= area.maxX, "\(card) is not in \(area)")
    #expect(canvas.drawing.looks[figure.id] == nil)
    #expect(pictures.renderingKeys.map(\.source) == [figure.source])
    window.close()
  }
}
