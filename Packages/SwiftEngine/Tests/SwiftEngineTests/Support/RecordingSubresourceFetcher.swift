import Fetch
import Synchronization

@testable import SwiftEngine

/// Answers every subresource request with a network error and keeps the requests, so a test
/// can read what a page asked for.
final class RecordingSubresourceFetcher: SubresourceFetching {
  private let recorded = Mutex<[Request]>([])

  var requests: [Request] { recorded.withLock { $0 } }

  func fetch(_ request: Request) async -> Response {
    recorded.withLock { $0.append(request) }
    return .networkError(NetworkError(.other, "recorded, not fetched"))
  }
}
