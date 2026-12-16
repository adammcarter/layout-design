/// Why a call's arguments do not keep to the schema its tool was advertised with.
struct ArgumentViolation: Error, Equatable {
  let message: String

  init(_ message: String) {
    self.message = message
  }
}
