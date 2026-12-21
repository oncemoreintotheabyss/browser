import Infra

extension ContentSecurityPolicy {
  /// Parses a serialized CSP (section 2.2.1). A policy that cannot be parsed has no directives.
  ///
  /// One addition to the algorithm: a directive whose name or value holds an ASCII control
  /// character (other than whitespace) is ignored, as the directive grammar does not allow one
  /// and as browsers and web-platform-tests `content-security-policy/parsing/invalid-bytes.html`
  /// expect. The algorithm alone would keep it and match nothing.
  ///
  /// https://w3c.github.io/webappsec-csp/#parse-serialized-policy
  public init(parsing serialized: String, source: Source, disposition: Disposition) {
    self.init(directives: [], disposition: disposition, source: source)
    for rawToken in serialized.strictlySplit(on: ";") {
      let token = rawToken.strippingLeadingAndTrailingASCIIWhitespace()
      guard !token.isEmpty, token.unicodeScalars.allSatisfy(\.isASCII),
        !token.unicodeScalars.contains(where: Self.isNonWhitespaceControl)
      else { continue }

      let words = token.splitOnASCIIWhitespace()
      let name = words[0].asciiLowercased()
      guard !contains(name) else { continue }

      directives.append(CSPDirective(name: name, value: Array(words.dropFirst())))
    }
  }

  /// A C0 control or delete that is not ASCII whitespace.
  private static func isNonWhitespaceControl(_ scalar: Unicode.Scalar) -> Bool {
    (scalar.isC0Control || scalar == "\u{7F}") && !scalar.isASCIIWhitespace
  }

  /// Parses each serialized CSP in a `Content-Security-Policy` or
  /// `Content-Security-Policy-Report-Only` field: the field's values split on commas. Policies
  /// with no directives are left out (section 2.2.2 steps 2 and 3).
  ///
  /// https://w3c.github.io/webappsec-csp/#parse-response-csp
  public static func policies(
    parsingHeaderValues values: [String],
    disposition: Disposition
  ) -> [ContentSecurityPolicy] {
    values.flatMap { $0.split(separator: ",", omittingEmptySubsequences: false) }
      .map { ContentSecurityPolicy(parsing: String($0), source: .header, disposition: disposition) }
      .filter { !$0.directives.isEmpty }
  }

  /// The policy of a `<meta http-equiv="Content-Security-Policy">` element's `content`, or nil
  /// when it has no directives. HTML's "Content security policy state" removes `report-uri`,
  /// `frame-ancestors`, and `sandbox`, which a `<meta>` cannot deliver, and enforces the rest.
  ///
  /// https://html.spec.whatwg.org/multipage/semantics.html#attr-meta-http-equiv-content-security-policy
  public init?(parsingMetaContent content: String) {
    self.init(parsing: content, source: .meta, disposition: .enforce)
    directives.removeAll { Self.notInMeta.contains($0.name) }
    guard !directives.isEmpty else { return nil }
  }

  private static let notInMeta: Set<String> = ["frame-ancestors", "report-uri", "sandbox"]
}
