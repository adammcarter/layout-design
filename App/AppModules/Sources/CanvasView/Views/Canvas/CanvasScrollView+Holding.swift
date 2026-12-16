import AppKit
import CanvasRender
import CoreBehaviour

extension CanvasScrollView {
  /// Draws the scene. While the left button is down, a scene whose area has changed means a
  /// drag is moving something, and while a text is edited in place, or its edit ends, it means
  /// typing re-flowed the drawing: from then on the view is the person's. Once it is the
  /// person's, every scene is shown so that what is still in it stays where it was on screen,
  /// even when the drawing has grown to the left or upwards.
  func showScene(_ newScene: DiagramScene) {
    isShowingScene = true
    defer {
      isShowingScene = false
    }

    let area = CanvasArea.rect(around: newScene)
    let oldArea = CanvasArea.rect(around: drawing.scene)
    let isTyping = newScene.textEditor != nil || drawing.scene.textEditor != nil
    if isPressing || isTyping, area != oldArea {
      following = .person
    }
    if following == .person, hold == nil {
      hold = CanvasHold(shownFrom: contentView.bounds.origin, areaOrigin: oldArea.origin)
    }

    drawing.scene = newScene
    drawing.setFrameSize(area.size)
    textEditing.show(newScene.textEditor, in: drawing)
    followIfSizesChanged()
    holdStill(areaOrigin: area.origin)
  }

  /// Notes the place a press begins at, so the drawing can be held still while it lasts.
  func pressBegan() {
    isPressing = true
    hold = CanvasHold(
      shownFrom: contentView.bounds.origin,
      areaOrigin: CanvasArea.rect(around: scene).origin,
    )
  }

  /// The window's diagram is about to carry out a command that changes it, and with it the
  /// drawing's size: from now on the view is the person's, held where it shows the drawing now,
  /// so the scenes that follow, the store's answer included, leave what stays in the drawing
  /// where it was on screen. A hold already taken since the person last moved the canvas stays.
  func holdForCommand() {
    if following != .person || hold == nil {
      hold = CanvasHold(
        shownFrom: contentView.bounds.origin,
        areaOrigin: CanvasArea.rect(around: scene).origin,
      )
    }
    following = .person
  }

  /// The button came up. The place stays held for the drop's answer.
  func pressEnded() {
    isPressing = false
  }

  /// Once the view is the person's, scrolls so every scene point is where it was on screen at
  /// the hold, however far the drawing's area has moved since.
  private func holdStill(areaOrigin: CGPoint) {
    guard following == .person, let hold else {
      return
    }

    var shown = contentView.bounds
    shown.origin = CGPoint(
      x: hold.shownFrom.x + hold.areaOrigin.x - areaOrigin.x,
      y: hold.shownFrom.y + hold.areaOrigin.y - areaOrigin.y,
    )
    contentView.scroll(to: contentView.constrainBoundsRect(shown).origin)
    reflectScrolledClipView(contentView)
  }
}
