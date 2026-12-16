import AppKit
import CoreBehaviour
import CoreDiagram
import DiagramFiles
import Foundation
import Testing
@testable import AppUI

/// The pasteboard as a window's diagram uses it: what it writes, what it reads back, and the
/// step of the next paste. Each test has a pasteboard of its own, never the general one.
@MainActor
struct DiagramClipboardTests {
  /// Runs the body with a pasteboard of a unique name, let go afterwards.
  private static func withPasteboard(_ body: (NSPasteboard) throws -> Void) rethrows {
    let pasteboard = NSPasteboard.withUniqueName()
    defer {
      pasteboard.releaseGlobally()
    }

    try body(pasteboard)
  }

  /// Everything in `DropStage.noted()`, copied where a window draws it: boxes, an arrow, and a
  /// note on a box that has no place of its own.
  private static func fragment() throws -> DiagramFragment {
    let diagram = try DropStage.noted()
    let scene = DiagramScene(diagram: diagram, measurer: MockTextMeasurer())
    var session = CanvasSession()
    session.selectAll(in: scene)
    return try #require(session.copying(on: scene, of: diagram))
  }

  @Test
  func `the app's own type for diagram items is under its bundle identifier`() {
    #expect(DiagramClipboard.itemsType.rawValue == "com.adammcarter.LayoutDesign.diagram-items")
  }

  @Test
  func `a fragment written is the diagram file's bytes of its own type, and reads back equal`(
  ) throws {
    try Self.withPasteboard { pasteboard in
      pasteboard.clearContents()
      pasteboard.setString("theirs", forType: .string)
      let fragment = try Self.fragment()
      let clipboard = DiagramClipboard(pasteboard)

      clipboard.write(fragment)

      #expect(pasteboard.types == [DiagramClipboard.itemsType])
      #expect(
        try pasteboard.data(forType: DiagramClipboard.itemsType)
          == DiagramFile.encode(fragment.diagram),
      )
      #expect(clipboard.holdsItems)
      #expect(clipboard.read() == fragment)
      #expect(fragment.diagram.notes.first?.position != nil)
    }
  }

  @Test
  func `a pasteboard holding only another app's data holds no items and reads as nothing`() {
    Self.withPasteboard { pasteboard in
      pasteboard.clearContents()
      pasteboard.setString("Hello", forType: .string)
      let clipboard = DiagramClipboard(pasteboard)

      #expect(!clipboard.holdsItems)
      #expect(clipboard.read() == nil)
    }
  }

  @Test(arguments: ["not a diagram", "{}", "{\"format\": 99}", ""])
  func `malformed data of the app's type reads as nothing`(text: String) {
    Self.withPasteboard { pasteboard in
      pasteboard.clearContents()
      pasteboard.setData(Data(text.utf8), forType: DiagramClipboard.itemsType)
      let clipboard = DiagramClipboard(pasteboard)

      #expect(clipboard.holdsItems)
      #expect(clipboard.read() == nil)
    }
  }

  @Test
  func `each saved paste of the same copy steps on, and any new copy starts again at one`(
  ) throws {
    try Self.withPasteboard { pasteboard in
      var clipboard = DiagramClipboard(pasteboard)
      let fragment = try Self.fragment()
      clipboard.write(fragment)
      #expect(clipboard.nextStep == 1)

      clipboard.pasted(step: 1, at: clipboard.change)
      #expect(clipboard.nextStep == 2)
      clipboard.pasted(step: 2, at: clipboard.change)
      #expect(clipboard.nextStep == 3)

      clipboard.write(fragment)
      #expect(clipboard.nextStep == 1)
      clipboard.pasted(step: 1, at: clipboard.change)
      pasteboard.clearContents()
      pasteboard.setString("theirs", forType: .string)
      #expect(clipboard.nextStep == 1)
    }
  }
}
