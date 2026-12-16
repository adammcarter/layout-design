import CoreGeometry
import CoreLayout
import Testing

/// The layout of groups over a family of 48 grouped diagrams made from seeds
/// (`GeneratedGroupedDiagram`), which nothing is tuned on one by one. Before the re-order
/// and the second pass their boxes' lines crossed 463 times in all flowing down and 423
/// flowing right; a spike of the two rules brought that to 199 and 201.
struct ArrangementGeneratedGroupsTests {
  @Test(arguments: [true, false])
  func `over the generated grouped diagrams, boxes' lines cross at most 210 times in all`(
    flowsDown: Bool,
  ) {
    var total = 0
    for diagram in GeneratedGroupedDiagram.family {
      let frames = diagram.arranged(flowsDown: flowsDown)
      total += diagram.score(of: frames, flowsDown: flowsDown).boxes.crossings
    }

    #expect(total <= 210)
  }

  /// Green today.
  @Test(arguments: [true, false])
  func `every generated grouped diagram keeps its boxes in their groups and 40 apart`(
    flowsDown: Bool,
  ) {
    var misplaced: [String] = []
    for diagram in GeneratedGroupedDiagram.family {
      let score = diagram.score(of: diagram.arranged(flowsDown: flowsDown), flowsDown: flowsDown)
      let floor = LayoutScore.gapFloor - 0.5
      let isPlaced = score.outsideGroup == 0 && score.overGroups == 0
        && score.smallestGroupGap >= floor && score.boxes.overlaps == 0
        && score.boxes.smallestGap >= floor
      if !isPlaced {
        misplaced.append(diagram.name)
      }
    }

    #expect(misplaced == [])
  }
}
