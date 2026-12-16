import CoreDiagram
import DiagramFiles
import Foundation
import Testing
@testable import AppUI

struct DiagramFileErrorLocalizedErrorTests {
  static let errors: [DiagramFileError] = [
    .notADiagramFile,
    .unsupportedFormat(1),
    .unknownField("shapes[0].kind"),
    .malformed("title"),
    .invalidDiagram(.invalidIdentifier("")),
    .cannotRead("no such file"),
    .cannotWrite("the disk is full"),
  ]

  @Test(arguments: errors)
  func `every refusal is described in one plain sentence`(error: DiagramFileError) throws {
    let description = try #require(error.errorDescription)

    #expect(!description.isEmpty)
    #expect(description.hasSuffix("."))
    #expect(error.localizedDescription == description)
  }

  @Test(arguments: errors)
  func `the sentence is also the failure reason, which the system's alert shows`(
    error: DiagramFileError,
  ) throws {
    let description = try #require(error.errorDescription)

    #expect(error.failureReason == description)
    #expect((error as NSError).localizedFailureReason == description)
  }
}
