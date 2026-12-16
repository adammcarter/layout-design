/// One render against its deadline and its caller's cancellation: whichever ends first is the
/// answer, and the others are ignored.
@MainActor
final class MermaidRenderRace {
  private var continuation: CheckedContinuation<Result<MermaidPicture, MermaidRenderError>, Never>?
  private var timer: Task<Void, Never>?

  func run(
    deadline: Duration,
    clock: any Clock<Duration>,
    work: @escaping @MainActor () async -> Result<MermaidPicture, MermaidRenderError>,
  ) async -> Result<MermaidPicture, MermaidRenderError> {
    await withTaskCancellationHandler {
      await withCheckedContinuation { continuation in
        guard !Task.isCancelled else {
          continuation.resume(returning: .failure(.cancelled))
          return
        }
        self.continuation = continuation
        timer = Task { @MainActor in
          do {
            try await clock.sleep(for: deadline)
          } catch {
            return
          }
          self.finish(.failure(.timedOut))
        }
        Task { @MainActor in
          let result = await work()
          self.finish(result)
        }
      }
    } onCancel: {
      Task { @MainActor in
        self.finish(.failure(.cancelled))
      }
    }
  }

  private func finish(_ result: Result<MermaidPicture, MermaidRenderError>) {
    timer?.cancel()
    timer = nil
    continuation?.resume(returning: result)
    continuation = nil
  }
}
