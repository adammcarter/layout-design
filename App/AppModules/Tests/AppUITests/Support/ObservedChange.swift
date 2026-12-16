/// Whether an observation's change has been told: `withObservationTracking`'s `onChange`
/// marks it, on the main actor where the tests change the model.
@MainActor
final class ObservedChange {
  private(set) var isMarked = false

  /// Marks the change. Called by `onChange`, which runs where the change is made: on the
  /// main actor in these tests.
  nonisolated func mark() {
    MainActor.assumeIsolated {
      isMarked = true
    }
  }
}
