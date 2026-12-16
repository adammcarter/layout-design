import MCP
import Testing
@testable import AgentMCP

struct ArgumentCheckTests {
  private let schema: Value = [
    "type": "object",
    "properties": [
      "name": ["type": "string"],
      "show": ["type": "boolean"],
      "kind": ["type": "string", "enum": ["service", "group"]],
      "nodes": [
        "type": "array",
        "items": [
          "type": "object",
          "properties": ["kind": ["type": "string"]],
          "required": ["kind"],
          "additionalProperties": false,
        ],
      ],
    ],
    "required": ["name"],
    "additionalProperties": false,
  ]

  @Test
  func `arguments that keep to the schema pass`() throws {
    try ArgumentCheck.check(
      ["name": "x", "show": false, "kind": "group", "nodes": [["kind": "service"]]],
      against: schema,
    )
  }

  @Test
  func `a missing required argument is refused by name`() {
    #expect(throws: ArgumentViolation("The arguments needs \"name\".")) {
      try ArgumentCheck.check(["show": true], against: schema)
    }
  }

  @Test
  func `an argument the schema never declared is refused by name`() throws {
    let violation = try #require(throws: ArgumentViolation.self) {
      try ArgumentCheck.check(["name": "x", "colour": "red"], against: schema)
    }

    #expect(violation.message.contains("\"colour\""))
  }

  @Test(arguments: [
    ["name": 3],
    ["name": "x", "show": "yes"],
    ["name": "x", "kind": "datastore"],
    ["name": "x", "nodes": "service"],
    ["name": .null],
  ] as [[String: Value]])
  func `a value of the wrong type or word is refused`(arguments: [String: Value]) {
    #expect(throws: ArgumentViolation.self) {
      try ArgumentCheck.check(arguments, against: schema)
    }
  }

  @Test
  func `a schema with no arguments says it takes nothing`() {
    let empty: Value = ["type": "object", "properties": [:], "additionalProperties": false]

    #expect(
      throws: ArgumentViolation(
        "The arguments has \"x\", which it does not take; it takes nothing.",
      ),
    ) {
      try ArgumentCheck.check(["x": 1], against: empty)
    }
  }

  @Test
  func `a type list takes a value of any type in it, and names them all when refused`() throws {
    let nullable: Value = [
      "type": "object",
      "properties": ["parent": ["type": ["string", "null"]]],
      "additionalProperties": false,
    ]

    try ArgumentCheck.check(["parent": "backend"], against: nullable)
    try ArgumentCheck.check(["parent": .null], against: nullable)
    #expect(throws: ArgumentViolation("parent must be a string or null, not 3.")) {
      try ArgumentCheck.check(["parent": 3], against: nullable)
    }
  }

  @Test
  func `a fault inside an array names its place`() throws {
    let violation = try #require(throws: ArgumentViolation.self) {
      try ArgumentCheck.check(
        ["name": "x", "nodes": [["kind": "service"], ["kind": "queue", "x": 1]]],
        against: schema,
      )
    }

    #expect(violation.message.hasPrefix("nodes[1] has \"x\""))
  }

  @Test(arguments: [1, 3])
  func `an array within its least and most items passes`(count: Int) throws {
    try ArgumentCheck.check(["ids": ids(count)], against: bounded)
  }

  @Test(arguments: [
    (0, "ids must hold at least 1 item, not 0."),
    (4, "ids must hold at most 3 items, not 4."),
  ])
  func `an array with too few or too many items is refused, saying how many it takes`(
    count: Int,
    message: String,
  ) {
    #expect(throws: ArgumentViolation(message)) {
      try ArgumentCheck.check(["ids": ids(count)], against: bounded)
    }
  }

  private var bounded: Value {
    [
      "type": "object",
      "properties": [
        "ids": ["type": "array", "items": ["type": "string"], "minItems": 1, "maxItems": 3],
      ],
      "additionalProperties": false,
    ]
  }

  private func ids(_ count: Int) -> Value {
    .array((0 ..< count).map { index in
      .string("id-\(index)")
    })
  }
}
