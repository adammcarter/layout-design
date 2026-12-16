import Foundation

/// Shows a file with the system's `open` command, in the background (`open -g`), so the app
/// that shows it does not come to the front. The command's input and output are the null
/// device, so it can neither read the protocol on standard input nor write onto standard output.
struct SystemDiagramShower: DiagramShowing {
  static let openCommand = URL(fileURLWithPath: "/usr/bin/open")

  let executable: URL

  init(executable: URL = Self.openCommand) {
    self.executable = executable
  }

  static func arguments(for file: URL) -> [String] {
    ["-g", file.path]
  }

  func show(_ file: URL) async throws(DiagramShowingError) {
    let process = Process()
    process.executableURL = executable
    process.arguments = Self.arguments(for: file)
    process.standardInput = FileHandle.nullDevice
    process.standardOutput = FileHandle.nullDevice
    process.standardError = FileHandle.nullDevice

    let outcome: Result<Int32, DiagramShowingError> =
      await withCheckedContinuation { continuation in
        process.terminationHandler = { finished in
          continuation.resume(returning: .success(finished.terminationStatus))
        }
        do {
          try process.run()
        } catch {
          process.terminationHandler = nil
          continuation.resume(returning: .failure(.couldNotStart(error.localizedDescription)))
        }
      }

    let status = try outcome.get()
    guard status == 0 else {
      throw .failed(status: status)
    }
  }
}
