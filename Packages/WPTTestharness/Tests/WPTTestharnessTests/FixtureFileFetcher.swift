import Foundation
import ScriptEngineInterface

/// A fetcher that answers each request later, from a task of its own, with the fixture file at
/// the request URL's path on any host, or a `data:` URL's text, and keeps every request it
/// was given: enough to show where a page's frames send their requests from.
@MainActor
final class FixtureFileFetcher: ResourceFetching {
  private let root: URL
  private(set) var requests: [ResourceRequest] = []

  /// A fetcher serving the files under `root`.
  init(root: URL) {
    self.root = root
  }

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    let response = fetchSynchronously(request)
    Task { @MainActor in
      await Task.yield()
      completion(response)
    }
  }

  /// A file that is not there is a 404 with an empty body. A file's headers are the lines of
  /// the `.headers` file beside it, as wptserve reads them. The request goes out with its
  /// client's URL, whole, as its referrer.
  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    requests.append(request)
    let text = body(for: request.url)
    let body = Array((text ?? "").utf8)
    return ResourceResponse(
      status: text == nil ? 404 : 200, headers: headers(for: request.url), body: body,
      urlList: [request.url], requestReferrer: request.client?.url)
  }

  private func headers(for url: String) -> [HeaderEntry] {
    guard !url.hasPrefix("data:"), let path = URL(string: url)?.path(),
      let text = try? String(contentsOf: root.appending(path: path + ".headers"), encoding: .utf8)
    else { return [] }
    return text.split(separator: "\n").compactMap { line in
      guard let colon = line.firstIndex(of: ":") else { return nil }
      let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
      return HeaderEntry(name: String(line[..<colon]), value: value)
    }
  }

  private func body(for url: String) -> String? {
    if url.hasPrefix("data:"), let comma = url.firstIndex(of: ",") {
      return url[url.index(after: comma)...].removingPercentEncoding ?? ""
    }
    guard let path = URL(string: url)?.path() else { return nil }
    return try? String(contentsOf: root.appending(path: path), encoding: .utf8)
  }
}
