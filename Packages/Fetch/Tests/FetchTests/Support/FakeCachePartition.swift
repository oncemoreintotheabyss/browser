import Synchronization

@testable import Fetch

/// A fake `HTTPCachePartition` for testing Fetch's side of the cache: it stores every
/// response it is given by URL, says a stored response needs validation when told to, and
/// records what it is asked. The real cache is the `HTTPCache` package.
final class FakeCachePartition: HTTPCachePartition {
  private struct State {
    var responses: [String: Response] = [:]
    var stale: Set<String> = []
    var staleWhileRevalidate: Set<String> = []
    var calls: [String] = []
  }

  private let state = Mutex(State())

  /// What it was asked, in order: `lookup`, `store`, `freshen`, `invalidate`.
  var calls: [String] { state.withLock { $0.calls } }

  func preload(
    _ response: Response, at url: String, needsValidation: Bool = false,
    isStaleWhileRevalidate: Bool = false
  ) {
    state.withLock { state in
      state.responses[url] = response
      if needsValidation { state.stale.insert(url) }
      if isStaleWhileRevalidate { state.staleWhileRevalidate.insert(url) }
    }
  }

  func storedResponse(for request: Request) async -> StoredResponse? {
    let key = request.currentURL.serialized
    return state.withLock { state in
      state.calls.append("lookup")
      guard request.method == .get, let response = state.responses[key] else { return nil }
      return StoredResponse(
        response: response, needsValidation: state.stale.contains(key), key: key,
        isStaleWhileRevalidate: state.staleWhileRevalidate.contains(key))
    }
  }

  func store(_ response: Response, for request: Request) async -> Response {
    let body = try? await response.body?.allBytes()
    var stored = response
    stored.body = body.map(ResponseBody.bytes)
    state.withLock { state in
      state.calls.append("store")
      state.responses[request.currentURL.serialized] = stored
    }
    return stored
  }

  func freshen(_ storedResponse: StoredResponse, with notModified: Response, for request: Request)
    async -> Response
  {
    state.withLock { state in
      state.calls.append("freshen")
      var response = storedResponse.response
      for header in notModified.headerList {
        response.headerList.set(name: header.name, value: header.value)
      }
      state.responses[storedResponse.key] = response
      state.stale.remove(storedResponse.key)
      return response
    }
  }

  func invalidate(for request: Request, response: Response) async {
    state.withLock { state in
      state.calls.append("invalidate")
      state.responses[request.currentURL.serialized] = nil
    }
  }
}
