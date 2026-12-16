import CoreDiagram
import Foundation
import Synchronization
@testable import AgentMCP

/// Gives a picture of a set number of bytes, or none, from a set size in points, and records
/// the focus and scale of every picture drawn.
final class MockDiagramPicturer: DiagramPicturing {
  private let byteCount: Int?
  private let points: (width: Double, height: Double)?
  private let asked = Mutex<[Drawing]>([])

  /// A picturer whose pictures are this many bytes, or that cannot draw when nil, from a size
  /// in points (5 by 10 unless given), or none when that is nil.
  init(
    byteCount: Int?,
    points: (width: Double, height: Double)? = (5, 10),
  ) {
    self.byteCount = byteCount
    self.points = points
  }

  /// The focus of each picture drawn, in order; nil for a picture of the whole diagram.
  var focuses: [Set<ItemIdentifier>?] {
    asked.withLock { asked in
      asked.map(\.focus)
    }
  }

  /// The blocks' pictures handed to each picture drawn, in order.
  var blockPictures: [[ItemIdentifier: BlockPicture]] {
    asked.withLock { asked in
      asked.map(\.pictures)
    }
  }

  /// The scale of each picture drawn, in order.
  var scales: [Double] {
    asked.withLock { asked in
      asked.map(\.scale)
    }
  }

  func pointSize(
    of _: Diagram,
    focus _: Set<ItemIdentifier>?,
  ) -> (width: Double, height: Double)? {
    points
  }

  func picture(
    of _: Diagram,
    focus: Set<ItemIdentifier>?,
    scale: Double,
    pictures: [ItemIdentifier: BlockPicture],
  ) -> DiagramPicture? {
    asked.withLock { asked in
      asked.append(Drawing(focus: focus, scale: scale, pictures: pictures))
    }
    return byteCount.map { count in
      DiagramPicture(png: Data(count: count), width: 10, height: 20)
    }
  }
}

/// What one picture was asked for with.
private struct Drawing {
  let focus: Set<ItemIdentifier>?
  let scale: Double
  let pictures: [ItemIdentifier: BlockPicture]
}
