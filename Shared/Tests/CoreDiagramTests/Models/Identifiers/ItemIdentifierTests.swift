import CoreDiagram
import Testing

struct ItemIdentifierTests {
  private static let acceptedTexts = [
    "a",
    "7",
    "orders-db",
    "note-2",
    "a-",
    "a--b",
    String(repeating: "a", count: 48),
  ]

  private static let refusedTexts = [
    "",
    "-api",
    "Orders",
    "orders db",
    "orders_db",
    "café",
    "api\n",
    String(repeating: "a", count: 49),
    String(repeating: "a", count: 47) + "é",
  ]

  @Test
  func `the longest id is 48 characters`() {
    #expect(ItemIdentifier.maximumLength == 48)
  }

  @Test(arguments: acceptedTexts)
  func `a well-formed id is accepted and kept as given`(text: String) throws {
    let identifier = try ItemIdentifier(validating: text)

    #expect(identifier.rawValue == text)
  }

  @Test(arguments: refusedTexts)
  func `anything else is refused carrying the text given`(text: String) {
    #expect(throws: DiagramError.invalidIdentifier(text)) {
      try ItemIdentifier(validating: text)
    }
  }

  @Test(arguments: acceptedTexts + refusedTexts)
  func `isWellFormed agrees with validating`(text: String) {
    let isAccepted = (try? ItemIdentifier(validating: text)) != nil

    #expect(ItemIdentifier.isWellFormed(text) == isAccepted)
  }

  @Test(arguments: acceptedTexts)
  func `description is the raw value`(text: String) throws {
    let identifier = try ItemIdentifier(validating: text)

    #expect(identifier.description == identifier.rawValue)
  }

  @Test
  func `equal ids are equal and hash alike`() throws {
    let first = try ItemIdentifier(validating: "orders-db")
    let second = try ItemIdentifier(validating: "orders-db")
    let other = try ItemIdentifier(validating: "orders")

    #expect(first == second)
    #expect(first != other)
    #expect(Set([first, second, other]).count == 2)
  }
}
