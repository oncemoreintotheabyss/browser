import Fetch
import ScriptEngineInterface
import WebURL

/// Fetches a page's requests and gives what its scripts may see of each response.
struct PageResponses: Sendable {
  let fetcher: Fetcher
  let translation: PageURLTranslation
  let retriesBody: PageFetcher.BodyRetry

  /// The response with its body read whole: nil for a network error, or for a body that
  /// fails. A safe request whose body failed goes out once more if `retriesBody` says so.
  func whole(_ request: Request) async -> ResourceResponse? {
    for attempt in 0...1 {
      var sent = request
      let response = await fetcher.fetch(updating: &sent)
      guard var resource = head(of: response) else { return nil }
      if case .url(let referrer) = sent.referrer {
        resource.requestReferrer = translation.incoming(referrer).serialized
      }
      // An element's request (a script's, a frame's) is the page's own, which reads an
      // opaque response's internal status, headers, and body; `fetch()` and `XMLHttpRequest`,
      // whose destination is the empty string, never see them.
      let isPagesOwn = request.destination != .none
      if isPagesOwn, response.type == .opaque, let unsafe = response.internalResponse,
        let unsafeHead = head(of: unsafe)
      {
        resource.status = unsafeHead.status
        resource.headers = unsafeHead.headers
      }
      let body = isPagesOwn ? response.internalResponse?.body : response.body
      do {
        resource.body = try await (body ?? response.body)?.allBytes() ?? []
        return resource
      } catch {
        let isRetried = retriesBody(error, response.url?.serialized)
        guard attempt == 0, request.method.isSafe, isRetried else { return nil }
      }
    }
    return nil
  }

  /// The response's head, nil for a network error, and its body, already being read ahead of
  /// the page off the main actor, so that a synchronous request blocking the main thread does
  /// not keep it from being read.
  @concurrent
  func readingAhead(_ request: Request) async -> (ResourceResponse?, ResponseReadAhead) {
    let response = await fetcher.fetch(request)
    guard response.type != .opaque else {
      return (head(of: response), ResponseReadAhead(hiding: response.internalResponse?.body))
    }
    return (head(of: response), ResponseReadAhead(response.body))
  }

  /// The response as the page sees it, without its body: nil for a network error.
  private func head(of response: Response) -> ResourceResponse? {
    guard !response.isNetworkError else { return nil }
    return ResourceResponse(
      type: response.type.rawValue, status: response.status,
      statusText: response.statusMessage,
      headers: response.headerList.map { HeaderEntry(name: $0.name, value: $0.value) },
      urlList: response.urlList.map { translation.incoming($0).serialized })
  }
}
