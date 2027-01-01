import ScriptEngineInterface

/// A fetcher for a page run without wptserve: it answers each request with what the server
/// would serve from the page's checkout, the file at the URL's path with the server's
/// substitutions when its name asks for them and the headers the files beside it give, and
/// with a 404 for anything else (a file that is not there, another site, a handler the server
/// runs). Each answer comes later, as a server's would.
@MainActor
public final class CheckoutFetcher: ResourceFetching {
  private let page: TestharnessPage

  /// A fetcher serving `page`'s checkout.
  public init(page: TestharnessPage) {
    self.page = page
  }

  public func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    let response = fetchSynchronously(request)
    Task { @MainActor in completion(response) }
  }

  public func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    guard let text = page.servedFile(at: request.url) else {
      return ResourceResponse(status: 404, statusText: "Not Found", urlList: [request.url])
    }
    return ResourceResponse(
      status: 200, statusText: "OK", headers: page.servedHeaders(at: request.url),
      body: Array(text.utf8), urlList: [request.url])
  }
}
