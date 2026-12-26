import WebSecurity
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

  /// The policy container's referrer policy for a request with no client, which main fetch
  /// uses when `referrerPolicy` is empty; a client's `referrerPolicy` takes its place. Empty
  /// means the default policy.
  public var policyContainerReferrerPolicy: ReferrerPolicy = .none

  /// The client's security state, which main fetch's Content Security Policy, mixed content,
  /// and upgrade-insecure-requests steps read. `nil` (a request with no client, such as one
  /// from the address bar) skips them.
  public var client: RequestClient?

  /// The nonce of the element that started the request, for CSP's nonce sources.
  ///
  /// https://fetch.spec.whatwg.org/#concept-request-nonce-metadata
  public var cryptographicNonceMetadata = ""

  /// The element's `integrity` attribute: the hashes main fetch checks the body against, and
  /// CSP's hash sources.
  ///
  /// https://fetch.spec.whatwg.org/#concept-request-integrity-metadata
  public var integrityMetadata = ""

  /// https://fetch.spec.whatwg.org/#concept-request-parser-metadata
  public var parserMetadata: ParserMetadata = .none

  /// A navigation that submits a form, which upgrade-insecure-requests upgrades even at the
  /// top level. HTML sets it.
  public var isFormSubmission = false

  /// Only `about`, `blob`, and `data` URLs may be fetched.
  public var isLocalURLsOnly = false

  /// Set by APIs such as `fetch()` that let script choose methods and headers.
  public var isUnsafeRequest = false

  public var usesCORSPreflight = false

  /// Whether fetch step 12 appended `Accept` because the request had none. CORS then leaves it
  /// out of the request's unsafe header names, as browsers do (see
  /// `corsUnsafeRequestHeaderNames`).
  var hasDefaultAccept = false

  /// Whether a navigation was triggered by user activation: `Sec-Fetch-User`. HTML sets it.
  ///
  /// https://w3c.github.io/webappsec-fetch-metadata/#request-user-activation
  public var userActivation = false

  /// Whether a navigation was explicitly caused by the user through the browser's own interface
  /// (the address bar, a bookmark), which no site is responsible for: `Sec-Fetch-Site: none`.
  public var isBrowserInitiated = false

  /// Whether the credentials the URL includes answer a 401 before the user is prompted, and
  /// win over an authentication entry. `XMLHttpRequest.open()` with a user name sets it.
  ///
  /// https://fetch.spec.whatwg.org/#concept-request-use-url-credentials-flag
  public var usesURLCredentials = false

  /// Where a 401 may prompt the user: the client's, if it is a window, unless said otherwise.
  /// A navigation sets `.traversable`, since it prompts in the navigable it loads into.
  ///
  /// https://fetch.spec.whatwg.org/#concept-request-window
  public var traversableForUserPrompts: TraversableForUserPrompts = .client

  /// The blob URL entry a `blob:` URL resolved to when it was parsed, which its scheme fetch
  /// reads: the URL's in the standard, which `WebURL` cannot carry, so the request holds it.
  ///
  /// https://url.spec.whatwg.org/#concept-url-blob-entry
  public var blobURLEntry: BlobURLEntry?

  /// The credential the provider gave for a 401, which an authentication fetch sends in
  /// place of the URL's: the standard sets it as the current URL's user name and password,
  /// which `WebURL` cannot set, and which would then show in the response's URL.
  var promptedCredential: ServerCredential?

  /// The challenge of the 401 an authentication fetch answers: the strongest one Fetch
  /// answers, so a Digest challenge's nonce is hashed in.
  var answeredChallenge: AuthenticationChallenge?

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

  /// Whether the current URL is a `blob:` URL with a blob URL entry, whose origin is the
  /// entry's environment's rather than the one its path names. Each document resolves blob
  /// URLs only against its own store, so that environment is the request's client and the
  /// URL is same origin with the request, even when the origin is opaque.
  ///
  /// https://url.spec.whatwg.org/#concept-url-origin
  var namesOwnBlob: Bool {
    guard case .origin = origin else { return false }
    return urlList.count == 1 && currentURL.scheme == "blob" && blobURLEntry != nil
  }

  /// HTTP-network fetch's "forceNewConnection", set when a 421 is fetched again: the network
  /// must not send it on a connection it already has. Internal, a hint to
  /// `NetworkFrameworkHTTP` rather than part of the contract.
  var forcesNewConnection = false

  /// For a WebSocket request, the subprotocols its handshake offers, in order; the standard
  /// puts them in a `Sec-WebSocket-Protocol` header, which Network.framework writes here.
  ///
  /// https://websockets.spec.whatwg.org/#concept-websocket-establish
  var webSocketProtocols: [String] = []

  /// A navigation request: destination "document", "embed", "frame", "iframe", or "object".
  ///
  /// https://fetch.spec.whatwg.org/#navigation-request
  public var isNavigationRequest: Bool { destination.isNavigation }

  /// A request for a document, as HTML's navigate algorithm makes one: mode "navigate",
  /// credentials "include", destination "document", service workers "none", and an opaque
  /// origin, browser-initiated and user-activated (a navigation from the address bar), which
  /// may prompt for credentials in the navigable it loads into. HTML's
  /// redirect mode is "manual", with HTML following each redirect itself; until there is a
  /// navigate algorithm, it is "follow".
  public static func navigation(to url: WebURL, referrer: Referrer = .noReferrer) -> Request {
    var request = Request(url: url)
    request.mode = .navigate
    request.isBrowserInitiated = true
    request.userActivation = true
    request.credentialsMode = .include
    request.destination = .document
    request.serviceWorkersMode = .none
    request.referrer = referrer
    request.origin = .origin(.opaque)
    request.traversableForUserPrompts = .traversable
    return request
  }
}
