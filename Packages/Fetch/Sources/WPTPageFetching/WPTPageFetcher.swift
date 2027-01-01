import Cookies
import DOM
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
  /// The page as its requests' client, with the policies of its `.headers` file.
  private let client: RequestClient

  /// The referrer policy the page's `.headers` file gives its policy container, a Referrer
  /// Policy token or the empty string: what its srcdoc documents inherit, for
  /// `TestharnessPage.run(referrerPolicy:)`.
  public let headerReferrerPolicy: String

  /// wptserve's usual ports and this run's, in pairs.
  private let ports: [(usual: Int, run: Int)]

  /// A fetcher for the page at `pageURL` (`TestharnessPage.url`), against `server`, trusting
  /// the certificate authority in `wptFolder` (the caller's `Suites/wpt`). `javaScriptSyntax`
  /// is what opaque-response blocking asks whether a body parses as a script; without one,
  /// every body that is not JSON counts as a script. `proxyAutoConfiguration` is the page's
  /// proxy auto-configuration file (`WPTServer.proxyAutoConfiguration(path:wptFolder:)`),
  /// which sends its requests through wptserve as a proxy; without one they go direct.
  public init(
    pageURL: String,
    server: WPTServer,
    wptFolder: URL,
    javaScriptSyntax: (any JavaScriptSyntaxChecking)? = nil,
    proxyAutoConfiguration: ProxyAutoConfiguration? = nil
  ) throws {
    let usual = ["http": [8000, 8001], "https": [8443, 8444], "h2": [9000]]
    let ports = usual.flatMap { scheme, ports in
      zip(ports, server.ports[scheme] ?? []).map { (usual: $0, run: $1) }
    }
    self.ports = ports
    var network = try server.network(wptFolder: wptFolder)
    if let proxyAutoConfiguration {
      var settings = ProxySettings.none
      settings.autoConfiguration = proxyAutoConfiguration
      network.proxySettings = settings
    }
    fetcher = Fetcher(
      network: UsualPortsNetwork(network: WPTResendingNetwork(network: network), ports: ports),
      cookieStore: cookies,
      javaScriptSyntax: javaScriptSyntax)
    guard let url = WebURL(pageURL) else { throw WPTServerError("\(pageURL) is not a URL") }
    self.pageURL = Self.moved(url, toRun: true, ports: ports)
    let path = url.path.serialized
    let headers = WPTPageHeaders(path: path, wptFolder: wptFolder)
    headerReferrerPolicy = ReferrerPolicy(header: headers.headerList).rawValue
    client = headers.client(
      pageURL: self.pageURL,
      metaReferrerPolicy: WPTPageMetaReferrer.policy(path: path, wptFolder: wptFolder))
  }

  /// The cookies its requests send and its responses set, for the page's `document.cookie`.
  public let cookies = InMemoryCookieStore()

  /// Whether `Fetcher` would block a request from the page to `url` as mixed content: a
  /// beacon from an `https` page to an `http` URL, which `sendBeacon()` then does not send.
  public func blocksAsMixedContent(_ url: String) -> Bool {
    guard let parsed = WebURL(url) else { return false }
    return client.mixedContent.shouldBlockRequest(
      currentURL: parsed, destination: .none, isTopLevelNavigation: false)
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
      completion(await Self.wholeResponse(fetcher, fetchRequest, ports: ports))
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
      let (response, readAhead) = await Self.readingAhead(fetcher, fetchRequest)
      guard !Task.isCancelled else {
        readAhead.cancel()
        return
      }
      guard let head = Self.head(for: response, ports: ports) else {
        completion(nil)
        return
      }
      let body = WPTStreamedBody(readAhead)
      streamed.body = body
      completion(StreamedResourceResponse(head: head, body: body))
    }
    return streamed
  }

  /// The response, its body already being read ahead of the page off the main actor, so
  /// that a synchronous request blocking the main thread does not keep it from being read.
  private nonisolated static func readingAhead(_ fetcher: Fetcher, _ request: Request) async
    -> (Response, WPTReadAhead)
  {
    let response = await fetcher.fetch(request)
    guard response.type != .opaque else {
      return (response, WPTReadAhead(hiding: response.internalResponse?.body))
    }
    return (response, WPTReadAhead(response.body))
  }

  /// How long a synchronous request may block the main thread before it is a network error.
  static let synchronousTimeLimit = DispatchTimeInterval.seconds(60)

  /// Blocks the main thread until wptserve answers, or `synchronousTimeLimit` passes and the
  /// fetch is cancelled: the fetch runs on a task of its own, off the main actor, which
  /// `Fetcher` never needs.
  public func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    guard let fetchRequest = self.request(for: request) else { return nil }
    let fetcher = fetcher
    let ports = ports
    let answer = SynchronousAnswer()
    let task = Task.detached {
      answer.give(await Self.wholeResponse(fetcher, fetchRequest, ports: ports))
    }
    guard let response = answer.wait(timeout: Self.synchronousTimeLimit) else {
      task.cancel()
      return nil
    }
    return response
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
    request.blobURLEntry = resource.blobURLEntry.map {
      BlobURLEntry(bytes: $0.bytes, type: $0.type)
    }
    request.origin = .origin(origin(resource.origin))
    request.destination = Destination(rawValue: resource.destination) ?? .none
    request.client = requestClient(for: resource.client, origin: request.origin)
    request.isUnsafeRequest = resource.isUnsafeRequest
    return request
  }

  /// The request's client: the page, with the policies of its `.headers` file and its
  /// `<meta name="referrer">`, for a request from the page's own document or one that names
  /// no document; for one from an iframe's document, that document, with its URL, origin,
  /// and referrer policy, and the page's other policies.
  private func requestClient(for document: ResourceClient?, origin: RequestOrigin)
    -> RequestClient
  {
    guard let document, let url = WebURL(document.url).map({ moved($0, toRun: true) }),
      url != pageURL
    else { return client }
    var frame = client
    frame.creationURL = url
    if case .origin(let documentOrigin) = origin { frame.origin = documentOrigin }
    frame.srcdocAncestorURL = document.srcdocAncestorURL.flatMap { WebURL($0) }.map {
      moved($0, toRun: true)
    }
    frame.referrerPolicy = ReferrerPolicy(rawValue: document.referrerPolicy) ?? .none
    return frame
  }

  /// The origin a request goes out from: that of the document that made it, an iframe's
  /// own, with its port moved to this run's, or the page's when it names none.
  private func origin(_ documentOrigin: DocumentOrigin?) -> WebURL.Origin {
    switch documentOrigin {
    case nil: pageURL.origin
    case .opaque: .opaque
    case .tuple(let serialized): WebURL(serialized).map { moved($0, toRun: true).origin } ?? .opaque
    }
  }

  private func referrer(_ referrer: String) -> Referrer {
    switch referrer {
    case "client": .client
    case "no-referrer": .noReferrer
    default: WebURL(referrer).map { .url(moved($0, toRun: true)) } ?? .client
    }
  }

  /// The response with its body read whole: nil for a network error, or for a body that
  /// fails. A safe request whose body stalled goes out once more (#1886): under load,
  /// wptserve can send a response's head and then nothing for longer than the timeout, and
  /// an `.h2.` page's requests all share the connection that stalls.
  private nonisolated static func wholeResponse(
    _ fetcher: Fetcher, _ request: Request, ports: [(usual: Int, run: Int)]
  ) async -> ResourceResponse? {
    for attempt in 0...1 {
      var sent = request
      let response = await fetcher.fetch(updating: &sent)
      guard var resource = head(for: response, ports: ports) else { return nil }
      if case .url(let referrer) = sent.referrer {
        resource.requestReferrer = moved(referrer, toRun: false, ports: ports).serialized
      }
      // An element's request (a script's, a frame's) is the page's own, which reads an
      // opaque response's internal status, headers, and body; `fetch()` and `XMLHttpRequest`,
      // whose destination is the empty string, never see them.
      let isPagesOwn = request.destination != .none
      if isPagesOwn, response.type == .opaque, let unsafe = response.internalResponse,
        let unsafeHead = head(for: unsafe, ports: ports)
      {
        resource.status = unsafeHead.status
        resource.headers = unsafeHead.headers
      }
      let body = isPagesOwn ? response.internalResponse?.body : response.body
      do {
        resource.body = try await (body ?? response.body)?.allBytes() ?? []
        return resource
      } catch {
        WPTNetworkLog.bodyFailure(error, url: response.url?.serialized)
        guard attempt == 0, request.method.isSafe, isStall(error) else { return nil }
      }
    }
    return nil
  }

  /// Whether a body failed because nothing arrived within the timeout.
  nonisolated static func isStall(_ error: any Error) -> Bool {
    (error as? NetworkError)?.kind == .timedOut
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

  /// `url` with wptserve's usual port moved to this run's, or back. A `blob:` URL has no
  /// port, but its origin is the URL its path holds, which moves.
  private nonisolated static func moved(
    _ url: WebURL, toRun: Bool, ports: [(usual: Int, run: Int)]
  ) -> WebURL {
    if url.scheme == "blob", let inner = WebURL(url.path.serialized), inner.port != nil {
      let query = url.query.map { "?" + $0 } ?? ""
      let fragment = url.fragment.map { "#" + $0 } ?? ""
      let serialized = moved(inner, toRun: toRun, ports: ports).serialized + query + fragment
      return WebURL("blob:" + serialized) ?? url
    }
    guard let port = url.port.map(Int.init),
      let pair = ports.first(where: { (toRun ? $0.usual : $0.run) == port })
    else { return url }
    var moved = url
    moved.attributes.port = String(toRun ? pair.run : pair.usual)
    return moved
  }
}
