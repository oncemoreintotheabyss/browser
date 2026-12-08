/// A form encoded as `text/plain`: each pair on a line of its own.
///
/// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#text/plain-encoding-algorithm
public struct PlainTextForm: Sendable {
  public static let contentType = "text/plain;charset=UTF-8"

  public let body: String

  public init(_ entries: [FormEntry]) {
    body = NameValuePairs.of(entries).map { "\($0.name)=\($0.value)\r\n" }.joined()
  }
}
