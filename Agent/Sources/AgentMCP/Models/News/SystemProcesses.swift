import Foundation

/// Asks the system whether a process exists by sending it no signal at all (`kill` with 0),
/// which only checks. Only "no such process" means it has gone; a process this one may not
/// signal still exists. A number of 0 or less names a group of processes, not one, so it is
/// never running.
struct SystemProcesses: ProcessChecking {
  func isRunning(_ process: Int32) -> Bool {
    guard process > 0 else {
      return false
    }

    return kill(process, 0) == 0 || errno != ESRCH
  }
}
