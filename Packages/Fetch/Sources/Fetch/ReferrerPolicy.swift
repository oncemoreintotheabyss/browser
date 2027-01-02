import WebURL

/// A referrer policy, from the Referrer Policy standard. The empty string means none, and
/// falls back to a policy defined elsewhere, or to the default.
///
/// https://w3c.github.io/webappsec-referrer-policy/#referrer-policies
public enum ReferrerPolicy: String, Sendable, Hashable, CaseIterable {
  case none = ""
  case noReferrer = "no-referrer"
  case noReferrerWhenDowngrade = "no-referrer-when-downgrade"
  case origin
  case originWhenCrossOrigin = "origin-when-cross-origin"
  case sameOrigin = "same-origin"
  case strictOrigin = "strict-origin"
  case strictOriginWhenCrossOrigin = "strict-origin-when-cross-origin"
  case unsafeURL = "unsafe-url"

  /// "strict-origin-when-cross-origin".
  ///
  /// https://w3c.github.io/webappsec-referrer-policy/#default-referrer-policy
  public static let `default` = ReferrerPolicy.strictOriginWhenCrossOrigin

  /// "Parse a referrer policy from a `Referrer-Policy` header": the last token that is a
  /// policy, so new policies can be deployed with fallbacks. `.none` when there is none, or
  /// when any value does not match the header's grammar, a list of tokens of letters and `-`.
  ///
  /// https://w3c.github.io/webappsec-referrer-policy/#parse-referrer-policy-from-header
  public init(header headerList: HeaderList) {
    let tokens = headerList.getDecodeAndSplit("Referrer-Policy") ?? []
    guard tokens.allSatisfy(Self.matchesTokenGrammar) else {
      self = .none
      return
    }
    self = tokens.compactMap(ReferrerPolicy.init).last { $0 != .none } ?? .none
  }

  /// `1*( ALPHA / "-" )`, or nothing: a list may have empty elements (RFC 9110 section 5.6.1).
  ///
  /// https://w3c.github.io/webappsec-referrer-policy/#referrer-policy-header
  private static func matchesTokenGrammar(_ token: String) -> Bool {
    token.utf8.allSatisfy { byte in
      (UInt8(ascii: "a")...UInt8(ascii: "z")).contains(byte | 0x20) || byte == UInt8(ascii: "-")
    }
  }

  /// "Determine request's referrer", for a referrer source URL and the request's current URL:
  /// the URL to send as `Referer`, or `nil` for no referrer. An empty policy is the default.
  ///
  /// https://w3c.github.io/webappsec-referrer-policy/#determine-requests-referrer
  public func referrer(source referrerSource: WebURL, currentURL: WebURL) -> WebURL? {
    guard var referrerURL = Self.stripped(referrerSource, originOnly: false),
      let referrerOrigin = Self.stripped(referrerSource, originOnly: true)
    else { return nil }
    if referrerURL.serialized.unicodeScalars.count > 4096 { referrerURL = referrerOrigin }
    let isSameOrigin = Self.isSameOrigin(referrerURL, currentURL)
    let isDowngrade =
      SecureContext.isPotentiallyTrustworthy(referrerURL)
      && !SecureContext.isPotentiallyTrustworthy(currentURL)
    switch self == .none ? Self.default : self {
    case .none, .noReferrer: return nil
    case .origin: return referrerOrigin
    case .unsafeURL: return referrerURL
    case .strictOrigin: return isDowngrade ? nil : referrerOrigin
    case .strictOriginWhenCrossOrigin:
      if isSameOrigin { return referrerURL }
      return isDowngrade ? nil : referrerOrigin
    case .sameOrigin: return isSameOrigin ? referrerURL : nil
    case .originWhenCrossOrigin: return isSameOrigin ? referrerURL : referrerOrigin
    case .noReferrerWhenDowngrade: return isDowngrade ? nil : referrerURL
    }
  }

  /// "Strip url for use as a referrer": no credentials and no fragment; with `originOnly`, no
  /// path and no query either. `nil` for a URL with a local scheme.
  ///
  /// https://w3c.github.io/webappsec-referrer-policy/#strip-url
  public static func stripped(_ url: WebURL, originOnly: Bool) -> WebURL? {
    guard !["about", "blob", "data"].contains(url.scheme) else { return nil }
    var stripped = url
    stripped.attributes.username = ""
    stripped.attributes.password = ""
    stripped.attributes.hash = ""
    if originOnly {
      stripped.attributes.pathname = "/"
      stripped.attributes.search = ""
    }
    return stripped
  }

  /// Whether the origins of two URLs are the same: both tuples with the same scheme, host,
  /// and port. An opaque origin is never the same as one computed separately.
  static func isSameOrigin(_ first: WebURL, _ second: WebURL) -> Bool {
    SameOrigin.check(first.origin, second.origin)
  }
}
