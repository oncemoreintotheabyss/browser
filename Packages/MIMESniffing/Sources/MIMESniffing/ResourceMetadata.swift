/// What the MIME type sniffing algorithm knows about a resource besides its bytes: the supplied
/// MIME type, the check-for-apache-bug flag, and the no-sniff flag.
///
/// https://mimesniff.spec.whatwg.org/#handling-a-resource
public struct ResourceMetadata: Sendable, Hashable {
  /// The supplied MIME type, or `nil` when it is undefined.
  public var suppliedMIMEType: MIMEType?

  /// Set when an HTTP `Content-Type` is one of the four values old Apache servers send for
  /// files they do not recognize.
  public var checksForApacheBug: Bool

  /// Set when the resource must not be sniffed: Fetch's "determine nosniff" (an
  /// `X-Content-Type-Options: nosniff` header), or the user agent's own choice.
  public var isNoSniff: Bool

  public init(
    suppliedMIMEType: MIMEType?, checksForApacheBug: Bool = false, isNoSniff: Bool = false
  ) {
    self.suppliedMIMEType = suppliedMIMEType
    self.checksForApacheBug = checksForApacheBug
    self.isNoSniff = isNoSniff
  }

  /// The metadata of a resource retrieved over HTTP, from the value of its `Content-Type`
  /// headers joined by `, ` (a header list's "get"), or `nil` when it has none.
  ///
  /// The supplied MIME type is Fetch's "extract a MIME type" of the headers, which is what
  /// Fetch and HTML hand to sniffing, rather than the bare last header value the MIME Sniffing
  /// Standard's section 5.1 parses; the two agree for a single header. The apache bug flag is
  /// checked on the last value, byte for byte, as section 5.1 says.
  ///
  /// https://mimesniff.spec.whatwg.org/#supplied-mime-type-detection-algorithm
  public init(contentType: String?, isNoSniff: Bool = false) {
    let lastValue = contentType.flatMap { MIMEType.splitHeaderValue($0).last }
    self.init(
      suppliedMIMEType: contentType.flatMap(MIMEType.extract(fromContentType:)),
      checksForApacheBug: lastValue.map(Self.isApacheBugValue) ?? false,
      isNoSniff: isNoSniff
    )
  }

  /// Whether `value` is, byte for byte, one of the `Content-Type` values that set the
  /// check-for-apache-bug flag. Bytes, not `String` equality, which is canonical equivalence.
  static func isApacheBugValue(_ value: String) -> Bool {
    apacheBugValues.contains(Array(value.utf8))
  }

  private static let apacheBugValues: Set<[UInt8]> = [
    Array("text/plain".utf8),
    Array("text/plain; charset=ISO-8859-1".utf8),
    Array("text/plain; charset=iso-8859-1".utf8),
    Array("text/plain; charset=UTF-8".utf8),
  ]
}
