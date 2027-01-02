import Foundation
import ScriptEngineInterface

/// A fetcher that answers each request later, from a task of its own as a network would,
/// with a `200` whose body is the request URL's path: enough to show that a page's fetches
/// go to the fetcher its caller gives and that the page waits for the answers. A script is
/// the fixture file at its path, since a page's own script comes through the fetcher too.
@MainActor
final class PathEchoFetcher: ResourceFetching {
  private let files = FixtureFileFetcher(
    root: URL(filePath: #filePath)
      .deletingLastPathComponent().deletingLastPathComponent().appending(path: "Fixtures/wpt"))

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    let response = fetchSynchronously(request)
    Task { @MainActor in
      await Task.yield()
      completion(response)
    }
  }

  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    if request.destination == "script" { return files.fetchSynchronously(request) }
    let path = URL(string: request.url)?.path() ?? ""
    return ResourceResponse(status: 200, body: Array(path.utf8), urlList: [request.url])
  }

  /// Blocks every `http` URL, as a page served over `https` does.
  func blocksAsMixedContent(_ url: String) -> Bool {
    url.hasPrefix("http:")
  }
}

/// Foundation's resolution of URLs, enough for a page's `Request` to resolve relative ones.
/// These pages set no `URL` attribute, so the setters fail. A URL with no host, such as a
/// `data:` URL, has an opaque origin.
struct FoundationURLs: URLParsing {
  func parse(_ input: String, base: String?) -> ParsedURL? {
    let baseURL = base.flatMap { URL(string: $0) }
    guard let url = URL(string: input, relativeTo: baseURL)?.absoluteURL, let scheme = url.scheme
    else { return nil }
    guard let host = url.host() else { return ParsedURL(href: url.absoluteString, origin: "null") }
    let port = url.port.map { ":\($0)" } ?? ""
    return ParsedURL(
      href: url.absoluteString, origin: "\(scheme)://\(host)\(port)", protocol: "\(scheme):")
  }

  func setting(_ attribute: URLAttribute, to value: String, on href: String) -> ParsedURL? {
    nil
  }
}
