import CoreBehaviour
import CoreDiagram

/// How the items in motion are painted while a change plays, on one clock in seconds. A change is
/// one transition: what it removed, what it altered and what it added all start at 0 s, each
/// track skipped when nothing is in it, and the motion lasts as long as the longest. What it
/// removed leaves, painted from the scene before: its arrows pull back into their start, their
/// labels and pinned notes fading with them, and its shapes, notes and figures shrink as they
/// fade, once those arrows have gone. What it altered cross-fades from how the scene before drew
/// it to how the scene after draws it. What it added arrives: shapes, notes and figures grow as
/// they fade in, and arrows draw themselves at full opacity from their start to their end,
/// unpainted until they start, from 0 s when nothing grows, else once the growing is
/// `arrowDrawingStart` through its time; their labels and badges fade in once their lines are
/// whole, and the notes pinned to them arrive then. A ring comes up round each item whose content
/// changed as its cross-fade starts. Made for Reduce Motion, nothing travels: what leaves and what
/// arrives only fades, at its own size and drawn whole, an added arrow from 0 s with its label and
/// the notes pinned to it; the cross-fades, the rings and a redraw are as they are. Every other
/// item has no look, so it is painted as it is. A
/// change too large for this is redrawn instead (`Redrawing`).
public struct CanvasMotion: Sendable {
  /// The most items the difference between the diagrams may list as added, removed or changed,
  /// counting its shapes, notes, figures and connectors, for the change to play in its beats;
  /// past it the whole drawing is redrawn, fading once between two pictures (`Redrawing`).
  public static let mostInBeats = 20

  /// How long the whole drawing takes to fade from one picture to the other when a change is
  /// redrawn.
  public static let redrawingTime = 0.35

  /// How a redraw fades: slow at first and slow to rest.
  public static let redrawingCurve = TimingCurve.easeInEaseOut

  /// How long removed arrows take to pull back.
  public static let arrowLeavingTime = 0.15

  /// How long removed shapes, notes and figures take to leave, once the arrows have.
  public static let itemLeavingTime = 0.2

  /// The size, from their own, removed shapes, notes and figures shrink to as they fade.
  public static let leavingEndScale = 0.92

  /// How what leaves eases: slow at first, leaving fast.
  public static let leavingCurve = TimingCurve.easeIn

  /// How long added items take to arrive, from the change's start.
  public static let arrivingTime = 0.25

  /// The size, from their own, added shapes, notes and figures grow from as they fade in.
  public static let arrivingStartScale = 0.92

  /// How what arrives eases: fast at first, coming to rest.
  public static let arrivingCurve = TimingCurve.easeOut

  /// How long an added arrow takes to draw itself from its start to its end.
  public static let arrowDrawingTime = 0.3

  /// How far through the arriving time the added shapes, notes and figures are, by time, when
  /// the added arrows start drawing.
  public static let arrowDrawingStart = 0.6

  /// How an added arrow draws itself: slow at first and slow to rest.
  public static let arrowDrawingCurve = TimingCurve.easeInEaseOut

  /// How long an added arrow's label and badge take to fade in, once its line is whole.
  public static let labelArrivingTime = 0.15

  /// How long an item a change altered takes to cross-fade from how the scene before drew it to
  /// how the scene after draws it, from the change's start.
  public static let changingTime = 0.25

  /// How an altered item cross-fades: slow at first and slow to rest.
  public static let changingCurve = TimingCurve.easeInEaseOut

  /// How long the ring round an item whose content changed takes to come in, from the start of
  /// the change's beat.
  public static let ringInTime = 0.12

  /// How long the ring takes to fade out, ending at `ringTime`.
  public static let ringOutTime = 0.3

  /// How long after the start of the change's beat the ring has gone.
  public static let ringTime = 0.8

  /// How long the whole motion lasts, in seconds; none when nothing moves.
  public let duration: Double

  /// The whole drawing's one fade, when the change is too large to play in its beats.
  private let redrawing: Redrawing?

  /// What leaves, as the scene before drew it.
  private let leaving: LeavingItems

  /// The added shapes, notes and figures, which grow as they fade in.
  private let growing: Set<ItemIdentifier>

  /// The added arrows, which draw themselves, and what waits for them.
  private let drawing: DrawingArrows

  /// What the change altered, which cross-fades, and what of it rings.
  private let changed: ChangedItems

  /// Whether the motion is made for Reduce Motion: what leaves or arrives only fades.
  private let isReduced: Bool

  private let arrowsLeave: MotionBeat
  private let itemsLeave: MotionBeat
  private let change: MotionBeat
  private let arrive: MotionBeat
  private let draw: MotionBeat
  private let labels: MotionBeat
  private let pinned: MotionBeat

  /// The motion of a change from the scene before, when there was one, to the scene after, as
  /// the difference between their diagrams says, with the items that arrive: those it added and
  /// what came with them. What the difference lists as removed leaves, as the scene before drew
  /// it, and what the scenes draw differently cross-fades (`ChangedItems`); with no scene before,
  /// nothing leaves or cross-fades. The arrows of the scene after that arrive or that the
  /// difference lists as added draw themselves (`DrawingArrows`); an arriving item the scene
  /// after does not hold counts with the shapes. Reduced, for Reduce Motion, nothing shrinks,
  /// grows or draws: what leaves and what arrives fades, and added arrows, their labels and the
  /// notes pinned to them fade in together from 0 s over `arrowDrawingTime`.
  public init(
    from before: DiagramScene?,
    to after: DiagramScene,
    difference: DiagramDifference,
    arriving items: Set<ItemIdentifier>,
    isReduced: Bool = false,
  ) {
    let leaving = LeavingItems(from: before, difference: difference)
    let drawing = DrawingArrows(to: after, difference: difference, arriving: items)
    let growing = items.subtracting(drawing.arrows).subtracting(drawing.notes)

    let arrowsLeave = MotionBeat(
      from: 0,
      lasting: Self.arrowLeavingTime,
      easing: Self.leavingCurve,
      isEmpty: leaving.arrows.isEmpty && leaving.withArrows.isEmpty,
    )
    let itemsLeave = MotionBeat(
      from: arrowsLeave.end,
      lasting: Self.itemLeavingTime,
      easing: Self.leavingCurve,
      isEmpty: leaving.items.isEmpty,
    )
    let moving = items.union(drawing.arrows)
    let changed = ChangedItems(from: before, to: after, difference: difference, arriving: moving)
    let change = MotionBeat(
      from: 0,
      lasting: Self.changingTime,
      easing: Self.changingCurve,
      isEmpty: changed.altered.isEmpty,
    )
    let arrive = MotionBeat(
      from: 0,
      lasting: Self.arrivingTime,
      easing: Self.arrivingCurve,
      isEmpty: growing.isEmpty,
    )
    let atOnce = MotionBeat(from: 0, lasting: 0, easing: Self.arrivingCurve, isEmpty: true)
    let draw = drawing.drawing(after: isReduced ? atOnce : arrive)
    let labels = isReduced ? atOnce : drawing.labelling(after: draw)
    let pinned = isReduced ? draw : drawing.pinning(after: draw)

    self.leaving = leaving
    self.drawing = drawing
    self.growing = growing
    self.arrowsLeave = arrowsLeave
    self.itemsLeave = itemsLeave
    self.changed = changed
    self.change = change
    self.arrive = arrive
    self.draw = draw
    self.labels = labels
    self.pinned = pinned
    self.isReduced = isReduced
    let ring = changed.ringed.isEmpty ? 0 : change.start + Self.ringTime
    let redrawing = Redrawing(from: before, to: after, difference: difference)
    self.redrawing = redrawing
    let ends = [itemsLeave.end, change.end, arrive.end, draw.end, labels.end, pinned.end, ring]
    duration = redrawing.map(\.beat.end) ?? ends.max() ?? 0
  }

  /// Whether the change is redrawn: the whole drawing fading once from a picture of the scene
  /// before to one of the scene after, as far along as `redrawProgress(at:)` says, with no look
  /// for any item.
  public var isRedraw: Bool {
    redrawing != nil
  }

  /// The shapes, notes and figures whose content the change changed: those whose text or style
  /// the difference lists as changed, drawn as the same kind in both scenes. A redraw lists them
  /// too, though nothing rings in it.
  public var ringed: Set<ItemIdentifier> {
    changed.ringed
  }

  /// How far a redraw has faded at the seconds from the motion's start, from 0, the picture of
  /// the scene before, to 1, the picture of the scene after; a time below 0 counts as 0, and one
  /// past the duration as the end. None when the change plays in its beats.
  public func redrawProgress(at seconds: Double) -> Double? {
    redrawing.map { redrawing in
      redrawing.beat.progress(at: min(max(seconds, 0), duration))
    }
  }

  /// How each item in motion is painted at the seconds from the motion's start; a time below 0
  /// counts as 0, and one past the duration as the end. A leaving arrow is drawn from its start
  /// as far as is left of it, as opaque as that; a leaving shape, note or figure fades and shrinks
  /// to `leavingEndScale`; an arriving shape, note or figure is as opaque as it has arrived and
  /// grows from `arrivingStartScale` to its own size; an arriving arrow is drawn as far as its
  /// beat has eased, fully opaque once it has started and not painted before, its label as
  /// opaque as it has faded in. An altered item has changed as far
  /// as its beat has eased, and a ring is as opaque as it has come in or is left of it. A redraw
  /// has no look for any item.
  public func looks(at seconds: Double) -> MotionLooks {
    guard redrawing == nil else {
      return MotionLooks(arriving: [:], leaving: [:])
    }

    let time = min(max(seconds, 0), duration)
    var looks = MotionLooks(arriving: [:], leaving: [:])

    let arrowsLeft = 1 - arrowsLeave.progress(at: time)
    for arrow in leaving.arrows {
      looks.leaving[arrow] = ItemLook(
        opacity: arrowsLeft,
        scale: 1,
        drawn: isReduced ? 1 : arrowsLeft,
      )
    }
    for note in leaving.withArrows {
      looks.leaving[note] = shrinking(left: arrowsLeft)
    }
    let itemsLeft = 1 - itemsLeave.progress(at: time)
    for item in leaving.items {
      looks.leaving[item] = shrinking(left: itemsLeft)
    }

    let arrived = arrive.progress(at: time)
    for item in growing {
      looks.arriving[item] = growing(arrived: arrived)
    }
    let drawn = draw.progress(at: time)
    for arrow in drawing.arrows {
      looks.arriving[arrow] = isReduced
        ? ItemLook(opacity: drawn, scale: 1)
        : ItemLook(
          opacity: drawn > 0 ? 1 : 0,
          scale: 1,
          drawn: drawn,
          labelOpacity: labels.progress(at: time),
        )
    }
    let noted = pinned.progress(at: time)
    for note in drawing.notes {
      looks.arriving[note] = growing(arrived: noted)
    }

    let progress = change.progress(at: time)
    for item in changed.altered {
      looks.changing[item] = progress
    }
    let ring = Self.ring(at: time - change.start)
    for item in changed.ringed {
      looks.rings[item] = ring
    }
    return looks
  }

  /// How opaque a ring is at the seconds from the start of the change's beat: coming in, easing
  /// out, over `ringInTime`, then whole, then fading out, easing in, over `ringOutTime` to
  /// none at `ringTime`.
  public static func ring(at seconds: Double) -> Double {
    let fadeStart = ringTime - ringOutTime
    guard seconds > 0, seconds < ringTime else {
      return 0
    }
    guard seconds < fadeStart else {
      return 1 - TimingCurve.easeIn.value(at: (seconds - fadeStart) / ringOutTime)
    }

    return TimingCurve.easeOut.value(at: seconds / ringInTime)
  }

  /// An arriving shape, note or figure with the part of it arrived, from 0, none, to 1, whole;
  /// reduced, at its own size throughout.
  private func growing(arrived: Double) -> ItemLook {
    guard !isReduced else {
      return ItemLook(opacity: arrived, scale: 1)
    }

    return ItemLook(
      opacity: arrived,
      scale: Self.arrivingStartScale + (1 - Self.arrivingStartScale) * arrived,
    )
  }

  /// A leaving shape, note or figure with the part of it left, from 1, whole, to 0, gone;
  /// reduced, at its own size throughout.
  private func shrinking(left: Double) -> ItemLook {
    guard !isReduced else {
      return ItemLook(opacity: left, scale: 1)
    }

    return ItemLook(opacity: left, scale: Self.leavingEndScale + (1 - Self.leavingEndScale) * left)
  }
}
