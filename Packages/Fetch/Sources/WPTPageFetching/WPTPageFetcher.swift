import Cookies
import DOM
import Fetch
import Foundation
import PageFetching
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
  private let page: PageFetcher

  /// The referrer policy the page's `.headers` file gives its policy container, a Referrer
  /// Policy token or the empty string: what its srcdoc documents inherit, for
  /// `TestharnessPage.run(referrerPolicy:)`.
  public let headerReferrerPolicy: String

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
    var network = try server.network(wptFolder: wptFolder)
    if let proxyAutoConfiguration {
      var settings = ProxySettings.none
      settings.autoConfiguration = proxyAutoConfiguration
      network.proxySettings = settings
    }
    let fetcher = Fetcher(
      network: UsualPortsNetwork(network: WPTResendingNetwork(network: network), ports: ports),
      cookieStore: cookies,
      javaScriptSyntax: javaScriptSyntax)
    guard let url = WebURL(pageURL) else { throw WPTServerError("\(pageURL) is not a URL") }
    let runURL = Self.moved(url, toRun: true, ports: ports)
    let path = url.path.serialized
    let headers = WPTPageHeaders(path: path, wptFolder: wptFolder)
    headerReferrerPolicy = ReferrerPolicy(header: headers.headerList).rawValue
    page = PageFetcher(
      fetcher: fetcher,
      client: headers.client(
        pageURL: runURL,
        metaReferrerPolicy: WPTPageMetaReferrer.policy(path: path, wptFolder: wptFolder)),
      translation: PageURLTranslation(
        outgoing: { Self.moved($0, toRun: true, ports: ports) },
        incoming: { Self.moved($0, toRun: false, ports: ports) }),
      retriesBody: { error, url in
        WPTNetworkLog.bodyFailure(error, url: url)
        return Self.isStall(error)
      })
  }

  /// The cookies its requests send and its responses set, for the page's `document.cookie`.
  public let cookies = InMemoryCookieStore()

  public func blocksAsMixedContent(_ url: String) -> Bool {
    page.blocksAsMixedContent(url)
  }

  public func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    page.fetch(request, completion: completion)
  }

  public func fetchStreaming(
    _ request: ResourceRequest,
    completion: @escaping @MainActor (StreamedResourceResponse?) -> Void
  ) -> any ResourceFetchCancelling {
    page.fetchStreaming(request, completion: completion)
  }

  public func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    page.fetchSynchronously(request)
  }

  /// Whether a body failed because nothing arrived within the timeout: its request goes out
  /// once more (#1886). Under load, wptserve can send a response's head and then nothing for
  /// longer than the timeout, and an `.h2.` page's requests all share the connection that
  /// stalls.
  nonisolated static func isStall(_ error: any Error) -> Bool {
    (error as? NetworkError)?.kind == .timedOut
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
