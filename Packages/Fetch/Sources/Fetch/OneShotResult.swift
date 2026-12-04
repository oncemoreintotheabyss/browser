import Synchronization

/// A result that callbacks race to deliver to one waiting task: the first delivery wins, later
/// ones are dropped, and a delivery that comes before the task waits is kept for it.
final class OneShotResult<Success: Sendable>: Sendable {
  private enum State {
    case empty
    case waiting(CheckedContinuation<Result<Success, NetworkError>, Never>)
    case delivered(Result<Success, NetworkError>)
    case done
  }

  private let state = Mutex(State.empty)

  /// Waits for the result, running `start` once the wait has begun. Cancelling the task
  /// delivers a `cancelled` network error and runs `onCancel`.
  func wait(
    start: () -> Void,
    onCancel: @escaping @Sendable () -> Void
  ) async throws(NetworkError) -> Success {
    let result = await withTaskCancellationHandler {
      await withCheckedContinuation { continuation in
        let early = state.withLock { state -> Result<Success, NetworkError>? in
          guard case .delivered(let result) = state else {
            state = .waiting(continuation)
            return nil
          }
          state = .done
          return result
        }
        if let early {
          continuation.resume(returning: early)
        } else {
          start()
        }
      }
    } onCancel: {
      deliver(.failure(NetworkError(.cancelled, "the fetch was cancelled")))
      onCancel()
    }
    return try result.get()
  }

  /// Delivers `result`, if nothing has been delivered yet; whether it was.
  @discardableResult
  func deliver(_ result: Result<Success, NetworkError>) -> Bool {
    let (isFirst, continuation) = state.withLock {
      state -> (Bool, CheckedContinuation<Result<Success, NetworkError>, Never>?) in
      switch state {
      case .empty:
        state = .delivered(result)
        return (true, nil)
      case .waiting(let continuation):
        state = .done
        return (true, continuation)
      case .delivered, .done:
        return (false, nil)
      }
    }
    continuation?.resume(returning: result)
    return isFirst
  }
}
