import ArgumentParser

/// An async command that only proves the async arm ran.
struct AsyncMarkerCommand: AsyncParsableCommand {
  func run() async throws {
    throw MarkerError.ranAsyncArm
  }
}
