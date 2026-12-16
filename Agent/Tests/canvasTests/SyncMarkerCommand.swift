import ArgumentParser

/// A sync command that only proves the sync arm ran.
struct SyncMarkerCommand: ParsableCommand {
  mutating func run() throws {
    throw MarkerError.ranSyncArm
  }
}
