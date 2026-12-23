import Cookies
import WebSecurity
import WebURL

/// Runs the Fetch standard's "fetch" for a request and returns the response once its headers
/// are in; an HTTP response's body may still be arriving as a stream.
///
/// A request's client is a `RequestClient`, not an environment settings object. Without one, a
/// request's origin "client" becomes an opaque origin, its referrer "client" becomes no
/// referrer, and its policy container's referrer policy is
/// `Request.policyContainerReferrerPolicy`.
///
/// https://fetch.spec.whatwg.org/#fetching
public struct Fetcher: Sendable {
  /// The HTTP layer under "HTTP-network fetch".
  public var network: any HTTPNetwork

  /// The default `User-Agent` value, sent when a request has none.
  ///
  /// https://fetch.spec.whatwg.org/#default-user-agent-value
  public var userAgent: String

  /// The `Accept-Language` value, sent when a request has none; `nil` sends none.
  public var acceptLanguage: String?

  /// Where cookies are kept: read for the `Cookie` request header and written from
  /// `Set-Cookie` response headers. `nil` is a user agent configured to disable cookies.
  public var cookieStore: (any CookieStore)?

  /// The Known HSTS Hosts (RFC 6797): `http` requests to them go out as `https`, and
  /// `Strict-Transport-Security` response headers update them. `nil` keeps no HSTS state.
  public var hstsStore: (any HSTSStore)?

  /// The HTTP cache. There is no client to determine a network partition key from, so every
  /// request uses this one partition. `nil` is no cache: every request's cache mode becomes
  /// "no-store".
  public var httpCache: (any HTTPCachePartition)?

  /// What CORS-preflight responses allowed, shared by the fetcher's copies. `nil` is no
  /// cache: every request that needs a preflight gets one.
  public var corsPreflightCache: CORSPreflightCache?

  /// What opaque-response blocking asks whether a "no-cors" response's body is a script.
  /// `nil` counts every body that is not JSON as one.
  public var javaScriptSyntax: (any JavaScriptSyntaxChecking)?

  /// Where a server's 401 gets credentials. `nil` never prompts: the 401 is the response,
  /// unless the URL's credentials answer it.
  public var serverCredentials: (any ServerCredentialProvider)?

  /// The authentication entries credentials that got through become, sent with later requests
  /// to the same origin. `nil` keeps none.
  public var authenticationEntries: AuthenticationEntries?

  /// "Mozilla/5.0 (", as the standard strongly encourages, then this engine.
  /// Shaped like Ladybird's: the platform token is frozen to what the major browsers send,
  /// because servers serve broken pages to one they don't recognize, and Chrome's and
  /// Safari's tokens follow ours, because some servers treat an unknown browser badly.
  /// The longer-term design (an honest default, masquerading only when needed) is issue 1315.
  public static let defaultUserAgent =
    "Mozilla/5.0 (\(userAgentPlatform)) Abyss/0.1 AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36"

  #if os(macOS)
    static let userAgentPlatform = "Macintosh; Intel Mac OS X 10_15_7"
  #else
    static let userAgentPlatform = "iPhone; CPU iPhone OS 27_3 like Mac OS X"
  #endif

  public init(
    network: any HTTPNetwork = NetworkFrameworkHTTP(),
    userAgent: String = defaultUserAgent,
    acceptLanguage: String? = AcceptLanguage.system,
    cookieStore: (any CookieStore)? = nil,
    hstsStore: (any HSTSStore)? = nil,
    httpCache: (any HTTPCachePartition)? = nil,
    corsPreflightCache: CORSPreflightCache? = CORSPreflightCache(),
    javaScriptSyntax: (any JavaScriptSyntaxChecking)? = nil,
    serverCredentials: (any ServerCredentialProvider)? = nil,
    authenticationEntries: AuthenticationEntries? = AuthenticationEntries()
  ) {
    self.javaScriptSyntax = javaScriptSyntax
    self.serverCredentials = serverCredentials
    self.authenticationEntries = authenticationEntries
    self.network = network
    self.userAgent = userAgent
    self.acceptLanguage = acceptLanguage
    self.cookieStore = cookieStore
    self.hstsStore = hstsStore
    self.httpCache = httpCache
    self.corsPreflightCache = corsPreflightCache
  }

  /// "Fetch": steps 4 and 12 (populating the request from its client, and `Accept`), then main
  /// fetch. Step 13's `Accept-Language` is appended in HTTP-network-or-cache fetch, out of
  /// CORS's sight. Never throws: every failure is a network error.
  public func fetch(_ request: Request) async -> Response {
    var request = request
    return await fetch(updating: &request)
  }

  /// "Fetch", leaving `request` as fetching left it: its referrer determined, and its URL
  /// list grown by the redirects it followed. A navigation reads them, for the new document's
  /// referrer and URL.
  ///
  /// https://html.spec.whatwg.org/multipage/browsing-the-web.html#populating-a-session-history-entry
  public func fetch(updating request: inout Request) async -> Response {
    Self.populateFromClient(&request)
    if !request.headerList.contains("Accept") {
      request.headerList.append(name: "Accept", value: Self.acceptValue(for: request))
      request.hasDefaultAccept = true
    }
    return await mainFetch(&request, isRecursive: false)
  }

  /// "Populate request from client": an origin "client" becomes the client's origin, or an
  /// opaque origin when there is no client.
  ///
  /// https://fetch.spec.whatwg.org/#populate-request-from-client
  static func populateFromClient(_ request: inout Request) {
    if case .client = request.origin { request.origin = .origin(request.client?.origin ?? .opaque) }
  }

  /// Fetch step 12's `Accept` value for the request's initiator and destination.
  static func acceptValue(for request: Request) -> String {
    let document = "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8"
    if request.initiator == .prefetch { return document }
    switch request.destination {
    case .document, .frame, .iframe: return document
    case .image: return "image/png,image/svg+xml,image/*;q=0.8,*/*;q=0.5"
    case .json: return "application/json,*/*;q=0.5"
    case .style: return "text/css,*/*;q=0.1"
    case .text: return "text/plain,*/*;q=0.5"
    default: return "*/*"
    }
  }
}
