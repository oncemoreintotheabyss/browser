import DOM

/// A request as `fetch()` hands it to the page's ``ResourceFetching``: what the `Request`
/// constructor made of its input and init.
///
/// The modes are the Fetch Standard's values as strings (`"cors"`, `"include"`,
/// `"manual"`, ...). Header names and values, like the body, are byte strings or bytes.
///
/// https://fetch.spec.whatwg.org/#concept-request
public struct ResourceRequest: Equatable, Sendable {
  /// The method, normalized: `GET`, `POST`, or another token.
  public var method: String

  /// The URL, parsed and serialized.
  public var url: String

  /// The header list, in order.
  public var headers: [HeaderEntry]

  /// The body's bytes, or nil for a null body.
  public var body: [UInt8]?

  /// `"same-origin"`, `"no-cors"`, or `"cors"`.
  public var mode: String

  /// `"omit"`, `"same-origin"`, or `"include"`.
  public var credentials: String

  /// `"default"`, `"no-store"`, `"reload"`, `"no-cache"`, `"force-cache"`, or
  /// `"only-if-cached"`.
  public var cache: String

  /// `"follow"`, `"error"`, or `"manual"`.
  public var redirect: String

  /// `"client"`, `"no-referrer"`, or a URL.
  public var referrer: String

  /// A referrer policy, or the empty string for the page's.
  public var referrerPolicy: String

  /// The integrity metadata, or the empty string.
  public var integrity: String

  /// The use-CORS-preflight flag: a preflight goes first even for a request a CORS-safelisted
  /// one would not need. `XMLHttpRequest` sets it when its upload object has listeners.
  ///
  /// https://fetch.spec.whatwg.org/#use-cors-preflight-flag
  public var usesCORSPreflight: Bool

  /// The unsafe-request flag: a method or header that is not CORS-safelisted needs a
  /// preflight. `fetch()` and `XMLHttpRequest` set it, as an author chose those; an
  /// `EventSource` does not, so its `Last-Event-ID` header needs none.
  ///
  /// https://fetch.spec.whatwg.org/#unsafe-request-flag
  public var isUnsafeRequest: Bool

  /// The use-URL-credentials flag: a 401 is answered with the user name and password in the
  /// URL. `XMLHttpRequest` sets it when its URL includes credentials.
  ///
  /// https://fetch.spec.whatwg.org/#concept-request-use-url-credentials-flag
  public var usesURLCredentials: Bool

  /// The blob a `blob:` URL named when the page parsed it, which the fetcher reads in its
  /// place, or nil: a URL whose blob was never made or was revoked names none.
  ///
  /// https://url.spec.whatwg.org/#concept-url-blob-entry
  public var blobURLEntry: ResourceBlob?

  /// The origin of the document whose window made the request, which the request goes out
  /// from, or nil for the page's own. An iframe's document has one of its own: its URL's, or
  /// a new opaque origin for a `data:` URL.
  ///
  /// https://fetch.spec.whatwg.org/#concept-request-origin
  public var origin: DocumentOrigin?

  /// The initiator: `"download"`, `"imageset"`, `"manifest"`, `"prefetch"`, `"prerender"`, or
  /// `"xslt"`, or the empty string, which most requests have. A prefetch's destination is
  /// empty, so this is what tells it from a `fetch()`.
  ///
  /// https://fetch.spec.whatwg.org/#concept-request-initiator
  public var initiator: String

  /// The destination: `"script"`, `"image"`, `"iframe"`, or another of the Fetch Standard's
  /// values, or the empty string, which `fetch()` and `XMLHttpRequest` send.
  ///
  /// https://fetch.spec.whatwg.org/#concept-request-destination
  public var destination: String

  /// The document whose window made the request, or nil for the page's own: an iframe's
  /// document has a URL and a policy container of its own.
  ///
  /// https://fetch.spec.whatwg.org/#concept-request-client
  public var client: ResourceClient?

  public init(
    method: String = "GET",
    url: String,
    headers: [HeaderEntry] = [],
    body: [UInt8]? = nil,
    mode: String = "cors",
    credentials: String = "same-origin",
    cache: String = "default",
    redirect: String = "follow",
    referrer: String = "client",
    referrerPolicy: String = "",
    integrity: String = "",
    usesCORSPreflight: Bool = false,
    isUnsafeRequest: Bool = true,
    usesURLCredentials: Bool = false,
    blobURLEntry: ResourceBlob? = nil,
    origin: DocumentOrigin? = nil,
    initiator: String = "",
    destination: String = "",
    client: ResourceClient? = nil
  ) {
    self.method = method
    self.url = url
    self.headers = headers
    self.body = body
    self.mode = mode
    self.credentials = credentials
    self.cache = cache
    self.redirect = redirect
    self.referrer = referrer
    self.referrerPolicy = referrerPolicy
    self.integrity = integrity
    self.usesCORSPreflight = usesCORSPreflight
    self.isUnsafeRequest = isUnsafeRequest
    self.usesURLCredentials = usesURLCredentials
    self.blobURLEntry = blobURLEntry
    self.origin = origin
    self.initiator = initiator
    self.destination = destination
    self.client = client
  }
}
