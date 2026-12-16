import CoreGeometry

public extension Arrangement {
  /// Arranges boxes in ranks along the flow, so that a link runs from one rank to a later
  /// one wherever the links allow it, and starts the arrangement at the origin.
  ///
  /// Every box that holds no other keeps its size. Boxes with no path of links between them
  /// are arranged apart and packed beside each other: in rows towards a shape wider than
  /// tall, or inside a group in lines across the flow, in order, each line as long as it
  /// can be without passing 720 across, the next line 64 on along the flow. A link that
  /// names a box outside the list, or joins a box to itself, is left out.
  ///
  /// A box that holds others is a group. Its boxes are arranged among themselves first; the
  /// group then takes the room they need and the padding round them, and is arranged as one
  /// box among its neighbours, so what is inside a group stays inside it and nothing else
  /// comes in. A link with an end inside a group, or on it, counts between the group and
  /// its neighbours as a link of the group's. Across the flow a group is lined up with its
  /// neighbours on the middle of the boxes inside it that hold nothing, however deep, not
  /// on the middle of its own frame. When the boxes of a level are put in order across the
  /// flow, a link that ends inside a group pulls from where the box it ends at sits in the
  /// group, not from the group's middle. A group's own size is not used. A container
  /// that names no box, names its own box or comes round in a loop is taken as none.
  ///
  /// The ends of a fan wrap: a rank of more than 8 boxes with no link on to a later rank and
  /// every link into it from one box, or one point a link passes through, that reaches
  /// further across the flow than the whole drawing would at 16 wide by 10 deep (10 by 16
  /// flowing right), wraps onto several lines of the same rank, in order, 40 apart along the
  /// flow, each as long as that reach lets it be. The drawing's room is that of every box
  /// that holds nothing, each with 40 added across and along, so the reach is the square
  /// root of 1.6 times that room, or of that room over 1.6 flowing right. Inside a group the
  /// same reach applies. Every other rank keeps one line.
  ///
  /// Once every box is placed, each group in turn, the outermost first, has the boxes it
  /// holds itself mirrored across the flow within its padding, each carrying whatever it
  /// holds unmirrored, when the straight lines between the middles of linked boxes then
  /// cross fewer times, or as many times and more than 0.5 shorter in all.
  ///
  /// Then, in a diagram with a group, the boxes are re-ordered across the flow, scope by
  /// scope: the boxes in no group first, then each group's own boxes, the outermost first.
  /// A scope's boxes are split into lines across the flow, boxes that overlap along the flow
  /// sharing a line, and each line tries every order when it has 5 boxes or fewer, else its
  /// reversal and each exchange of two neighbours, laid from where it started with its gaps
  /// kept in sequence; inside a group each order is also tried slid across within the
  /// padding, to a quarter-step of its spare room or level with a box it is linked to. Only
  /// the straight lines between linked boxes that hold neither count; a line takes the order
  /// that crosses fewest, the shorter between equals, when that is strictly fewer than
  /// before, keeps inside its group and brings no two of the scope's boxes nearer than 39.5,
  /// or than they already were. The scopes are swept again until nothing moves, at most 10
  /// times.
  ///
  /// Last, a diagram with a group is arranged a second time with each group's own boxes in
  /// the order of where across the flow the boxes linked to them from outside the group lie
  /// on average, mirrored and re-ordered the same way, and that is kept when those lines
  /// cross strictly fewer times than the first. A diagram with no group is arranged as if
  /// none of this were here.
  init(
    of boxes: [ArrangementBox],
    joinedBy links: [ArrangementLink],
    flow: ArrangementFlow,
    groupPadding: ArrangementPadding = .none,
  ) {
    let arranger = GroupArranger(boxes: boxes, links: links, flow: flow, padding: groupPadding)

    self.init(frames: arranger.frames())
  }

  /// Arranges boxes none of which holds another, from the origin. A box's line is how far
  /// across the flow from its middle it is lined up with what it is linked to, and each link
  /// comes with where on its boxes its ends lie. Each part's long ranks wrap at the arranger's
  /// reach. Parts that no link joins are packed into rows, or inside a group into lines across
  /// the flow.
  internal static func flat(
    sizes: [Size],
    lines: [Double],
    links: [(link: ArrangementLink, shift: LinkShift)],
    arranger: PartArranger,
    isInGroup: Bool,
  ) -> [Rect] {
    let flow = arranger.flow
    let parts = ArrangementPart.parts(boxCount: sizes.count, links: links)
    let partFrames = parts.map { part in
      arranger.frames(
        of: part,
        sizes: part.boxes.map { sizes[$0] },
        lines: part.boxes.map { lines[$0] },
      )
    }
    let partSizes = partFrames.map { frames in
      Size(
        width: frames.map(\.maxX).max() ?? 0,
        height: frames.map(\.maxY).max() ?? 0,
      )
    }
    let origins = isInGroup
      ? PartPacker.lines(of: partSizes, flow: flow)
      : PartPacker.origins(of: partSizes)

    var frames = Array(repeating: Rect(origin: .zero, size: .zero), count: sizes.count)
    for (part, placed) in zip(parts, zip(partFrames, origins)) {
      for (box, frame) in zip(part.boxes, placed.0) {
        frames[box] = Rect(
          origin: Point(x: frame.minX + placed.1.x, y: frame.minY + placed.1.y),
          size: frame.size,
        )
      }
    }

    return frames
  }
}
