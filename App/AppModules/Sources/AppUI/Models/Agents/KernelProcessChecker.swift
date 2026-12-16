import Darwin

/// Asks the kernel with `kill(pid, 0)`, which sends no signal: success, or EPERM (a process the
/// app may not signal), means alive; ESRCH means gone. An id that names no single process (zero
/// or below) is never alive.
struct KernelProcessChecker: ProcessChecking {
  func isAlive(_ processIdentifier: Int32) -> Bool {
    guard processIdentifier > 0 else {
      return false
    }

    return kill(processIdentifier, 0) == 0 || errno != ESRCH
  }
}
