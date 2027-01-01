/// What a navigation posts, a form's entries encoded as its `enctype` asks: the body of the
/// navigation's request, and its `Content-Type`.
///
/// https://html.spec.whatwg.org/multipage/browsing-the-web.html#post-resource
public struct POSTResource: Equatable, Sendable {
  public var body: [UInt8]

  /// The value of the request's `Content-Type` header, a multipart body's boundary included.
  public var contentType: String

  public init(body: [UInt8], contentType: String) {
    self.body = body
    self.contentType = contentType
  }
}
