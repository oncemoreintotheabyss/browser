/// An HTTP cache partition (RFC 9111), as HTTP-network-or-cache fetch uses one: Fetch decides
/// when to look in it, when to validate, and what to do with each cache mode; the partition
/// decides what may be stored, what matches, and how fresh it is. The `HTTPCache` package has
/// the real one.
///
/// Responses are stored after their content codings are decoded. `Content-Encoding` stays in
/// their header lists, as it does in every response Fetch hands on.
///
/// https://fetch.spec.whatwg.org/#concept-http-network-or-cache-fetch
public protocol HTTPCachePartition: Sendable {
  /// "Selecting a response from the cache, possibly needing validation" (RFC 9111 section 4):
  /// the stored response whose method, URL, and `Vary`ing request headers match `request`,
  /// with the `Age` header it is served with, or `nil`. It needs validation when it is stale
  /// or a directive says so, in the request or in the response.
  func storedResponse(for request: Request) async -> StoredResponse?

  /// "Storing responses in caches" (section 3): stores `response` to `request` if it may be,
  /// replacing what it replaces. Returns the response to hand on: when its body is a stream,
  /// the returned one stores the body as it is read, and the response is stored once the
  /// body ends.
  func store(_ response: Response, for request: Request) async -> Response

  /// "Freshening stored responses upon validation" (section 4.3.4): updates the stored
  /// response's header fields from `notModified`, a 304 to the conditional `request`, and
  /// returns it as it now is.
  func freshen(_ storedResponse: StoredResponse, with notModified: Response, for request: Request)
    async -> Response

  /// "Invalidating stored responses" (section 4.4), after `request`, whose method is unsafe,
  /// got the non-error `response`.
  func invalidate(for request: Request, response: Response) async

  /// "Combining partial content" (section 3.4): the whole response, made from a stored part
  /// whose `rangeToRequest` was asked for and `partial`, the 206 that answered it, and stored;
  /// nil when they do not fit together.
  func complete(_ storedResponse: StoredResponse, with partial: Response, for request: Request)
    async -> Response?

  /// "Serving stale responses" (section 4.2.4) when the cache is disconnected: the stored
  /// response to use, stale, after `request`, which was validating it, got a network error
  /// from the network; nil when it may not be served stale.
  func responseAfterNetworkError(validating storedResponse: StoredResponse, for request: Request)
    async -> Response?
}

extension HTTPCachePartition {
  /// A partition that does not serve stale responses after a network error lets it through.
  public func responseAfterNetworkError(
    validating storedResponse: StoredResponse, for request: Request
  ) async -> Response? {
    nil
  }

  /// A partition that never offers a stored part combines nothing.
  public func complete(
    _ storedResponse: StoredResponse, with partial: Response, for request: Request
  )
    async -> Response?
  {
    nil
  }
}

/// A response a cache partition holds, as it would be served.
public struct StoredResponse: Sendable {
  /// The stored response, its body whole, with `Age` set.
  public var response: Response

  /// Whether it must be validated with the server before it is used: Fetch's "stale
  /// response" (RFC 9111 sections 4.2 and 5.2).
  public var needsValidation: Bool

  /// The partition's name for it, so `freshen` updates this one and no other.
  public var key: String

  /// Whether, though it needs validation, it may be used while it is validated in the
  /// background: Fetch's "stale-while-revalidate response" (RFC 5861 section 3).
  public var isStaleWhileRevalidate: Bool

  /// For a stored part of the resource offered to a request for all of it: the `Range` value
  /// that asks the server for the rest, whose 206 `complete(_:with:for:)` combines with it.
  /// The stored response itself is not to be used.
  public var rangeToRequest: String?

  public init(
    response: Response,
    needsValidation: Bool,
    key: String,
    isStaleWhileRevalidate: Bool = false,
    rangeToRequest: String? = nil
  ) {
    self.rangeToRequest = rangeToRequest
    self.response = response
    self.needsValidation = needsValidation
    self.key = key
    self.isStaleWhileRevalidate = isStaleWhileRevalidate
  }
}
