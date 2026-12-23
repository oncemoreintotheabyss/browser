/// A response as the page's ``ResourceFetching`` answers `fetch()`: already filtered, as a
/// script may see it, with its body read whole.
///
/// https://fetch.spec.whatwg.org/#concept-response
public struct ResourceResponse: Equatable, Sendable {
  /// `"basic"`, `"cors"`, `"opaque"`, or `"opaqueredirect"`.
  public var type: String

  /// The status code: zero for an opaque response.
  public var status: Int

  /// The status message, a byte string.
  public var statusText: String

  /// The header list a script may see, in order.
  public var headers: [HeaderEntry]

  /// The body's bytes.
  public var body: [UInt8]

  /// Every URL the request went to, the last one the response came from; empty for an
  /// opaque redirect.
  public var urlList: [String]

  /// The referrer the request went out with once fetched, serialized, or nil for none: what
  /// a navigation's new document reads as `document.referrer`.
  ///
  /// https://html.spec.whatwg.org/multipage/dom.html#dom-document-referrer
  public var requestReferrer: String?

  public init(
    type: String = "basic",
    status: Int,
    statusText: String = "",
    headers: [HeaderEntry] = [],
    body: [UInt8] = [],
    urlList: [String],
    requestReferrer: String? = nil
  ) {
    self.type = type
    self.status = status
    self.statusText = statusText
    self.headers = headers
    self.body = body
    self.urlList = urlList
    self.requestReferrer = requestReferrer
  }

  /// The response's URL: the last of its URL list, or the empty string.
  public var url: String { urlList.last ?? "" }

  /// Whether the request was redirected on its way.
  public var isRedirected: Bool { urlList.count > 1 }
}
