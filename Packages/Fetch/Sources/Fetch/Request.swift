import WebURL

/// A request, the input to fetch: the fields a document loader needs now, each with the
/// standard's default. Fields for features not built yet (clients, service workers, the HTTP
/// cache, integrity, priority) are left out until those exist; see the package's Seams.
///
/// https://fetch.spec.whatwg.org/#concept-request
public struct Request: Sendable {
  public var method: Method = .get

  /// The URL list: the request's URL, then each URL a redirect led to. Never empty.
  ///
  /// https://fetch.spec.whatwg.org/#concept-request-url-list
  public internal(set) var urlList: [WebURL]

  public var headerList = HeaderList()

  /// The body, all at once. `nil` for none.
  public var body: [UInt8]?

  public var mode: RequestMode = .noCORS
  public var credentialsMode: CredentialsMode = .sameOrigin
  public var redirectMode: RedirectMode = .follow
  public var cacheMode: CacheMode = .default
  public var serviceWorkersMode: ServiceWorkersMode = .all
  public var origin: RequestOrigin = .client
  public var referrer: Referrer = .client
  public var referrerPolicy: ReferrerPolicy = .none
  public var destination: Destination = .none
  public var initiator: Initiator = .none

  /// The referrer policy of the request's client's policy container, which main fetch uses
  /// when `referrerPolicy` is empty. There is no client or policy container yet, so the
  /// caller says it; empty means the default policy.
  public var policyContainerReferrerPolicy: ReferrerPolicy = .none

  /// Only `about`, `blob`, and `data` URLs may be fetched.
  public var isLocalURLsOnly = false

  /// Set by APIs such as `fetch()` that let script choose methods and headers.
  public var isUnsafeRequest = false

  public var usesCORSPreflight = false

  public internal(set) var redirectCount = 0
  public internal(set) var responseTainting: ResponseTainting = .basic

  public init(url: WebURL) {
    urlList = [url]
  }

  /// The request's URL, the first in the URL list.
  ///
  /// https://fetch.spec.whatwg.org/#concept-request-url
  public var url: WebURL { urlList[0] }

  /// The last URL in the URL list.
  ///
  /// https://fetch.spec.whatwg.org/#concept-request-current-url
  public var currentURL: WebURL {
    get { urlList[urlList.count - 1] }
    set { urlList[urlList.count - 1] = newValue }
  }

  /// A navigation request: destination "document", "embed", "frame", "iframe", or "object".
  ///
  /// https://fetch.spec.whatwg.org/#navigation-request
  public var isNavigationRequest: Bool { destination.isNavigation }

  /// A request for a document, as HTML's navigate algorithm makes one: mode "navigate",
  /// credentials "include", destination "document", service workers "none", and an opaque
  /// origin (a navigation from the address bar). HTML's redirect mode is "manual", with HTML
  /// following each redirect itself; until there is a navigate algorithm, it is "follow".
  public static func navigation(to url: WebURL, referrer: Referrer = .noReferrer) -> Request {
    var request = Request(url: url)
    request.mode = .navigate
    request.credentialsMode = .include
    request.destination = .document
    request.serviceWorkersMode = .none
    request.referrer = referrer
    request.origin = .origin(.opaque)
    return request
  }
}
