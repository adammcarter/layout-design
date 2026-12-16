import CoreDiagram
import CoreGeometry
import Testing

/// Edits that cannot be made when their turn comes, each refused by name with its ids.
struct DiagramApplyingRefusalTests {
  @Test(arguments: takenCases + missingReferenceCases + missingItemCases + wrongSortCases)
  func `an edit that cannot be made is refused by name with its ids`(rule: RuleCase) throws {
    let expected = try rule.makeExpectedError()

    #expect(throws: expected) {
      try rule.makeDiagram()
    }
  }

  private static func applying(_ edits: [DiagramEdit]) throws -> Diagram {
    try EditSample.diagram().applying(edits)
  }
}

extension DiagramApplyingRefusalTests {
  static let takenCases: [RuleCase] = [
    RuleCase(testDescription: "a shape added with a shape's id") {
      try applying([.addShape(Sample.shape("web"))])
    } makeExpectedError: {
      try .duplicateIdentifier(Sample.identifier("web"))
    },
    RuleCase(testDescription: "a shape added with a note's id") {
      try applying([.addShape(Sample.shape("note-1"))])
    } makeExpectedError: {
      try .duplicateIdentifier(Sample.identifier("note-1"))
    },
    RuleCase(testDescription: "a connector added with a connector's id") {
      try applying([.addConnector(Sample.connector("web--api", from: "db", to: "web"))])
    } makeExpectedError: {
      try .duplicateIdentifier(Sample.identifier("web--api"))
    },
    RuleCase(testDescription: "a note added with a shape's id") {
      try applying([.addNote(Sample.note("db"))])
    } makeExpectedError: {
      try .duplicateIdentifier(Sample.identifier("db"))
    },
    RuleCase(testDescription: "a taken id added even though the call removes it later") {
      try applying([.addShape(Sample.shape("web")), .remove(Sample.identifier("web"))])
    } makeExpectedError: {
      try .duplicateIdentifier(Sample.identifier("web"))
    },
    RuleCase(testDescription: "the same new shape added twice in one call") {
      try applying([.addShape(Sample.shape("cache")), .addShape(Sample.shape("cache"))])
    } makeExpectedError: {
      try .duplicateIdentifier(Sample.identifier("cache"))
    },
  ]

  static let missingReferenceCases: [RuleCase] = [
    RuleCase(testDescription: "a connector added to a missing shape") {
      try applying([.addConnector(Sample.connector("web--ghost", from: "web", to: "ghost"))])
    } makeExpectedError: {
      try .connectorEndNotFound(
        connector: Sample.identifier("web--ghost"),
        end: Sample.identifier("ghost"),
      )
    },
    RuleCase(testDescription: "a connector changed to start at a missing shape") {
      try applying([.changeConnector(Sample.connector("web--api", from: "ghost", to: "api"))])
    } makeExpectedError: {
      try .connectorEndNotFound(
        connector: Sample.identifier("web--api"),
        end: Sample.identifier("ghost"),
      )
    },
    RuleCase(testDescription: "a shape added inside a frame added after it") {
      try applying([
        .addShape(Sample.shape("cache", container: "region")),
        .addShape(Sample.shape("region", form: .frame)),
      ])
    } makeExpectedError: {
      try .containerNotFound(
        shape: Sample.identifier("cache"),
        container: Sample.identifier("region"),
      )
    },
    RuleCase(testDescription: "a note pinned to a shape added after it") {
      try applying([
        .addNote(Sample.note("note-4", pinnedTo: "cache")),
        .addShape(Sample.shape("cache")),
      ])
    } makeExpectedError: {
      try .noteTargetNotFound(
        note: Sample.identifier("note-4"),
        target: Sample.identifier("cache"),
      )
    },
    RuleCase(testDescription: "a note added pinned to a missing item") {
      try applying([.addNote(Sample.note("note-4", pinnedTo: "ghost"))])
    } makeExpectedError: {
      try .noteTargetNotFound(
        note: Sample.identifier("note-4"),
        target: Sample.identifier("ghost"),
      )
    },
    RuleCase(testDescription: "a note changed to pin to a removed connector") {
      try applying([
        .remove(Sample.identifier("web--api")),
        .changeNote(Sample.note("note-3", pinnedTo: "web--api")),
      ])
    } makeExpectedError: {
      try .noteTargetNotFound(
        note: Sample.identifier("note-3"),
        target: Sample.identifier("web--api"),
      )
    },
  ]

  static let missingItemCases: [RuleCase] = [
    RuleCase(testDescription: "a change to a missing shape") {
      try applying([.changeShape(Sample.shape("ghost"))])
    } makeExpectedError: {
      try .itemNotFound(Sample.identifier("ghost"))
    },
    RuleCase(testDescription: "a change to a missing connector") {
      try applying([.changeConnector(Sample.connector("ghost", from: "web", to: "api"))])
    } makeExpectedError: {
      try .itemNotFound(Sample.identifier("ghost"))
    },
    RuleCase(testDescription: "a change to a missing note") {
      try applying([.changeNote(Sample.note("ghost"))])
    } makeExpectedError: {
      try .itemNotFound(Sample.identifier("ghost"))
    },
    RuleCase(testDescription: "a move of a missing item") {
      try applying([.move(Sample.identifier("ghost"), to: nil)])
    } makeExpectedError: {
      try .itemNotFound(Sample.identifier("ghost"))
    },
    RuleCase(testDescription: "a resize of a missing item") {
      try applying([.resize(Sample.identifier("ghost"), to: nil)])
    } makeExpectedError: {
      try .itemNotFound(Sample.identifier("ghost"))
    },
    RuleCase(testDescription: "a removal of a missing item") {
      try applying([.remove(Sample.identifier("ghost"))])
    } makeExpectedError: {
      try .itemNotFound(Sample.identifier("ghost"))
    },
    RuleCase(testDescription: "the same item removed twice in one call") {
      try applying([.remove(Sample.identifier("db")), .remove(Sample.identifier("db"))])
    } makeExpectedError: {
      try .itemNotFound(Sample.identifier("db"))
    },
    RuleCase(testDescription: "a change to a connector its shape's removal took") {
      try applying([
        .remove(Sample.identifier("db")),
        .changeConnector(Sample.connector("api--db", from: "api", to: "web")),
      ])
    } makeExpectedError: {
      try .itemNotFound(Sample.identifier("api--db"))
    },
    RuleCase(testDescription: "a move of a note its connector's removal took") {
      try applying([
        .remove(Sample.identifier("api--db")),
        .move(Sample.identifier("note-2"), to: nil),
      ])
    } makeExpectedError: {
      try .itemNotFound(Sample.identifier("note-2"))
    },
  ]

  static let wrongSortCases: [RuleCase] = [
    RuleCase(testDescription: "a shape change naming a connector") {
      try applying([.changeShape(Sample.shape("web--api"))])
    } makeExpectedError: {
      try .wrongSortOfItem(Sample.identifier("web--api"))
    },
    RuleCase(testDescription: "a shape change naming a note") {
      try applying([.changeShape(Sample.shape("note-1"))])
    } makeExpectedError: {
      try .wrongSortOfItem(Sample.identifier("note-1"))
    },
    RuleCase(testDescription: "a connector change naming a shape") {
      try applying([.changeConnector(Sample.connector("web", from: "web", to: "api"))])
    } makeExpectedError: {
      try .wrongSortOfItem(Sample.identifier("web"))
    },
    RuleCase(testDescription: "a note change naming a connector") {
      try applying([.changeNote(Sample.note("api--db"))])
    } makeExpectedError: {
      try .wrongSortOfItem(Sample.identifier("api--db"))
    },
    RuleCase(testDescription: "a move naming a connector") {
      try applying([.move(Sample.identifier("web--api"), to: nil)])
    } makeExpectedError: {
      try .wrongSortOfItem(Sample.identifier("web--api"))
    },
    RuleCase(testDescription: "a resize naming a note") {
      try applying([.resize(Sample.identifier("note-1"), to: Size(width: 50, height: 50))])
    } makeExpectedError: {
      try .wrongSortOfItem(Sample.identifier("note-1"))
    },
    RuleCase(testDescription: "a resize naming a connector") {
      try applying([.resize(Sample.identifier("api--db"), to: nil)])
    } makeExpectedError: {
      try .wrongSortOfItem(Sample.identifier("api--db"))
    },
  ]
}
