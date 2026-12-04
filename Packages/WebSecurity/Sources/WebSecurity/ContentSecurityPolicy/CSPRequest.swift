import WebURL

/// What Content Security Policy reads from a Fetch request. Fetch builds one from its `Request`.
///
/// https://fetch.spec.whatwg.org/#concept-request
public struct CSPRequest: Sendable, Hashable {
  /// The request's first URL, which violation reports name.
  public var url: WebURL
  /// The request's current URL, after redirects, which is what is matched.
  public var currentURL: WebURL
  public var destination: RequestDestination
  public var initiator: RequestInitiator
  /// The cryptographic nonce metadata: the nonce of the element that started the request.
  public var nonce: String
  /// The integrity metadata: the element's `integrity` attribute.
  public var integrityMetadata: String
  public var parserMetadata: ParserMetadata
  public var redirectCount: Int

  public init(
    url: WebURL,
    currentURL: WebURL? = nil,
    destination: RequestDestination,
    initiator: RequestInitiator = .none,
    nonce: String = "",
    integrityMetadata: String = "",
    parserMetadata: ParserMetadata = .none,
    redirectCount: Int = 0
  ) {
    self.url = url
    self.currentURL = currentURL ?? url
    self.destination = destination
    self.initiator = initiator
    self.nonce = nonce
    self.integrityMetadata = integrityMetadata
    self.parserMetadata = parserMetadata
    self.redirectCount = redirectCount
  }
}
