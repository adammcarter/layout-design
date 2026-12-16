import Foundation
import MermaidRender
import Synchronization

/// Draws every text as a solid PDF page of a set size, or refuses the texts it was told to, and
/// records every text and appearance it was asked for.
final class MockMermaidRenderer: MermaidRendering {
  /// The PDF every drawn picture holds.
  let pdf: Data

  private let width: Double
  private let height: Double
  private let failures: [String: MermaidRenderError]
  private let asked = Mutex<[(source: String, appearance: MermaidAppearance)]>([])

  /// A renderer whose pictures are this many points (300 by 200 unless given), refusing the
  /// texts in failures with their errors.
  init(
    width: Double = 300,
    height: Double = 200,
    failures: [String: MermaidRenderError] = [:],
  ) {
    self.width = width
    self.height = height
    self.failures = failures
    pdf = TestPDF.solid(width: min(width, 400), height: min(height, 400))
  }

  /// Every text asked for, in order.
  var sources: [String] {
    asked.withLock { asked in
      asked.map(\.source)
    }
  }

  /// Every appearance asked for, in order.
  var appearances: [MermaidAppearance] {
    asked.withLock { asked in
      asked.map(\.appearance)
    }
  }

  func render(
    _ source: String,
    appearance: MermaidAppearance,
  ) async throws(MermaidRenderError) -> MermaidPicture {
    asked.withLock { asked in
      asked.append((source, appearance))
    }
    if let failure = failures[source] {
      throw failure
    }

    return MermaidPicture(pdf: pdf, width: width, height: height)
  }
}
