import CoreDiagram
import Testing

struct PresetNameTests {
  private static let acceptedTexts = [
    "a",
    "7",
    "service",
    "async-call",
    "a-",
    "a--b",
    String(repeating: "a", count: 48),
  ]

  private static let refusedTexts = [
    "",
    "-service",
    "Service",
    "async call",
    "async_call",
    "café",
    "service\n",
    String(repeating: "a", count: 49),
    String(repeating: "a", count: 47) + "é",
  ]

  @Test(arguments: acceptedTexts)
  func `a well-formed name is accepted and kept as given`(text: String) throws {
    let name = try PresetName(validating: text)

    #expect(name.rawValue == text)
  }

  @Test(arguments: refusedTexts)
  func `anything else is refused carrying the text given`(text: String) {
    #expect(throws: DiagramError.invalidPresetName(text)) {
      try PresetName(validating: text)
    }
  }

  @Test(arguments: acceptedTexts + refusedTexts)
  func `isWellFormed agrees with validating`(text: String) {
    let isAccepted = (try? PresetName(validating: text)) != nil

    #expect(PresetName.isWellFormed(text) == isAccepted)
  }

  @Test(arguments: acceptedTexts)
  func `description is the raw value`(text: String) throws {
    let name = try PresetName(validating: text)

    #expect(name.description == name.rawValue)
  }

  @Test(arguments: acceptedTexts + refusedTexts)
  func `a preset name follows the same rule as an item identifier`(text: String) {
    #expect(PresetName.isWellFormed(text) == ItemIdentifier.isWellFormed(text))
  }

  @Test
  func `equal names are equal and hash alike`() throws {
    let first = try PresetName(validating: "service")
    let second = try PresetName(validating: "service")
    let other = try PresetName(validating: "queue")

    #expect(first == second)
    #expect(first != other)
    #expect(Set([first, second, other]).count == 2)
  }
}
