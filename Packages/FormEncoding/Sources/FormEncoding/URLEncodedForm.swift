/// A form encoded as `application/x-www-form-urlencoded`, UTF-8.
///
/// https://url.spec.whatwg.org/#concept-urlencoded-serializer
public struct URLEncodedForm: Sendable {
  public static let contentType = "application/x-www-form-urlencoded"

  /// The serialized pairs, `name=value` joined by `&`.
  public let body: String

  public init(_ entries: [FormEntry]) {
    body = URLEncodedSerializer.serialize(NameValuePairs.of(entries))
  }
}
