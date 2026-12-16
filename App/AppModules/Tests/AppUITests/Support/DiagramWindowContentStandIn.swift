import SwiftUI
@testable import AppUI

/// A window's content as `DiagramWindow` hands it the window's diagram, with no file. Its
/// animations are turned off unless the test says otherwise, so a control that comes or goes
/// does so at once in a window that is never shown and so never plays an animation to its end.
struct DiagramWindowContentStandIn: View {
  let live: LiveDiagram
  var animates = false

  var body: some View {
    DiagramViewerContent(scene: live.scene, editing: live, live: live) { input in
      live.pointer(input)
    } onTextEdit: { outcome in
      live.textEdit(outcome)
    }
    .transaction { transaction in
      transaction.disablesAnimations = !animates
    }
  }
}
