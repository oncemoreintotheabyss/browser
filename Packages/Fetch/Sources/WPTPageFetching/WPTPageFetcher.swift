import Cookies
import Fetch
import Foundation
import ScriptEngineInterface
import WebURL

/// A test page's `fetch()`, for pages run through `WPTTestharness`: each request goes
/// through one `Fetcher` (so the page's fetches share a CORS-preflight cache) to wptserve, from
/// the page's URL as its client.
///
/// The page's URL is on wptserve's usual ports (`TestharnessPage.origin`), but this run's
/// server listens on ports of its own (`WPTServer`): each URL's port is moved to this run's
/// on the way out, and back on the way in, so the page sees the ports it expects.
@MainActor
public final class WPTPageFetcher: ResourceFetching {
  private let fetcher: Fetcher
  private let pageURL: WebURL

  /// wptserve's usual ports and this run's, in pairs.
  private let ports: [(usual: Int, run: Int)]

  /// A fetcher for the page at `pageURL` (`TestharnessPage.url`), against `server`, trusting
  /// the certificate authority in `wptFolder` (the caller's `Suites/wpt`). `javaScriptSyntax`
  /// is what opaque-response blocking asks whether a body parses as a script; without one,
  /// every body that is not JSON counts as a script.
  public init(
    pageURL: String,
    server: WPTServer,
    wptFolder: URL,
    javaScriptSyntax: (any JavaScriptSyntaxChecking)? = nil
  ) throws {
    let usual = ["http": [8000, 8001], "https": [8443, 8444], "h2": [9000]]
    let ports = usual.flatMap { scheme, ports in
      zip(ports, server.ports[scheme] ?? []).map { (usual: $0, run: $1) }
    }
    self.ports = ports
    let network = try server.network(wptFolder: wptFolder)
    fetcher = Fetcher(
      network: UsualPortsNetwork(network: WPTResendingNetwork(network: network), ports: ports),
      cookieStore: InMemoryCookieStore(),
      javaScriptSyntax: javaScriptSyntax)
    guard let url = WebURL(pageURL) else { throw WPTServerError("\(pageURL) is not a URL") }
    self.pageURL = Self.moved(url, toRun: true, ports: ports)
  }

  public func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    guard let fetchRequest = self.request(for: request) else {
      completion(nil)
      return
    }
    let fetcher = fetcher
    let ports = ports
    Task { @MainActor in
      let response = await fetcher.fetch(fetchRequest)
      completion(await Self.resourceResponse(for: response, ports: ports))
    }
  }

  /// Answers with the head as soon as `Fetcher` has it, and the body read from the
  /// connection only as the page reads it. Cancelling cancels the fetch's task, or drops the
  /// body, either of which closes the connection.
  public func fetchStreaming(
    _ request: ResourceRequest,
    completion: @escaping @MainActor (StreamedResourceResponse?) -> Void
  ) -> any ResourceFetchCancelling {
    let streamed = WPTStreamedFetch()
    guard let fetchRequest = self.request(for: request) else {
      completion(nil)
      return streamed
    }
    let fetcher = fetcher
    let ports = ports
    streamed.task = Task { @MainActor in
      let response = await fetcher.fetch(fetchRequest)
      guard !Task.isCancelled else { return }
      guard let head = Self.head(for: response, ports: ports) else {
        completion(nil)
        return
      }
      let body = WPTStreamedBody(response.body)
      streamed.body = body
      completion(StreamedResourceResponse(head: head, body: body))
    }
    return streamed
  }

  /// Blocks the main thread until wptserve answers: the fetch runs on a task of its own,
  /// off the main actor, which `Fetcher` never needs.
  public func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    guard let fetchRequest = self.request(for: request) else { return nil }
    let fetcher = fetcher
    let ports = ports
    let answer = SynchronousAnswer()
    Task.detached {
      let response = await fetcher.fetch(fetchRequest)
      answer.give(await Self.resourceResponse(for: response, ports: ports))
    }
    return answer.wait()
  }

  private func request(for resource: ResourceRequest) -> Request? {
    guard let url = WebURL(resource.url) else { return nil }
    var request = Request(url: moved(url, toRun: true))
    request.method = Method(resource.method)
    request.headerList = HeaderList(resource.headers.map { Header(name: $0.name, value: $0.value) })
    request.body = resource.body
    request.mode = RequestMode(rawValue: resource.mode) ?? .cors
    request.credentialsMode = CredentialsMode(rawValue: resource.credentials) ?? .sameOrigin
    request.cacheMode = CacheMode(rawValue: resource.cache) ?? .default
    request.redirectMode = RedirectMode(rawValue: resource.redirect) ?? .follow
    request.referrer = referrer(resource.referrer)
    request.referrerPolicy = ReferrerPolicy(rawValue: resource.referrerPolicy) ?? .none
    request.integrityMetadata = resource.integrity
    request.usesCORSPreflight = resource.usesCORSPreflight
    request.usesURLCredentials = resource.usesURLCredentials
    request.origin = .origin(pageURL.origin)
    request.client = RequestClient(creationURL: pageURL)
    request.isUnsafeRequest = true
    return request
  }

  private func referrer(_ referrer: String) -> Referrer {
    switch referrer {
    case "client": .client
    case "no-referrer": .noReferrer
    default: WebURL(referrer).map { .url(moved($0, toRun: true)) } ?? .client
    }
  }

  private nonisolated static func resourceResponse(
    for response: Response, ports: [(usual: Int, run: Int)]
  ) async -> ResourceResponse? {
    guard var resource = head(for: response, ports: ports) else { return nil }
    do {
      resource.body = try await response.body?.allBytes() ?? []
    } catch {
      WPTNetworkLog.bodyFailure(error, url: response.url?.serialized)
      return nil
    }
    return resource
  }

  /// The response as the page sees it, without its body: nil for a network error.
  nonisolated static func head(
    for response: Response, ports: [(usual: Int, run: Int)]
  ) -> ResourceResponse? {
    guard !response.isNetworkError else { return nil }
    return ResourceResponse(
      type: response.type.rawValue, status: response.status,
      statusText: response.statusMessage,
      headers: response.headerList.map { HeaderEntry(name: $0.name, value: $0.value) },
      urlList: response.urlList.map { moved($0, toRun: false, ports: ports).serialized })
  }

  private func moved(_ url: WebURL, toRun: Bool) -> WebURL {
    Self.moved(url, toRun: toRun, ports: ports)
  }

  /// `url` with wptserve's usual port moved to this run's, or back.
  private nonisolated static func moved(
    _ url: WebURL, toRun: Bool, ports: [(usual: Int, run: Int)]
  ) -> WebURL {
    guard let port = url.port.map(Int.init),
      let pair = ports.first(where: { (toRun ? $0.usual : $0.run) == port })
    else { return url }
    var moved = url
    moved.attributes.port = String(toRun ? pair.run : pair.usual)
    return moved
  }
}
