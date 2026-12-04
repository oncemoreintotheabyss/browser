import Foundation
import WebURL

/// The Public Suffix List: the domains under which anyone can register a
/// name, such as `com`, `co.uk`, or `github.io`. Cookies may not be set for a
/// public suffix (RFC 6265bis, draft-ietf-httpbis-rfc6265bis-22, 5.7 step 9),
/// and a site is a registrable domain (HTML's "obtain a site").
///
/// The rules and the algorithm are those of https://publicsuffix.org/list/,
/// with the ICANN and private sections both in use, as browsers do.
public struct PublicSuffixList: Sendable {
  /// The list bundled with this package, a copy of Mozilla's list at the
  /// commit `script/update-public-suffix-list` pins.
  public static let bundled: PublicSuffixList = {
    guard
      let url = Bundle.module.url(forResource: "public_suffix_list", withExtension: "dat"),
      let text = try? String(contentsOf: url, encoding: .utf8)
    else {
      preconditionFailure("The Cookies package's bundled public_suffix_list.dat is missing")
    }
    return PublicSuffixList(text)
  }()

  private var normalRules: Set<String> = []
  private var wildcardRules: Set<String> = []
  private var exceptionRules: Set<String> = []

  /// Reads a list in the format of `public_suffix_list.dat`: one rule per
  /// line, up to the first whitespace; `//` starts a comment line. A rule in
  /// Unicode is converted to ASCII, as hosts are.
  public init(_ text: String) {
    for line in text.split(whereSeparator: \.isNewline) where !line.hasPrefix("//") {
      guard let rule = line.split(whereSeparator: \.isWhitespace).first else { continue }

      if rule.hasPrefix("!") {
        Self.insert(rule.dropFirst(), into: &exceptionRules)
      } else if rule.hasPrefix("*.") {
        Self.insert(rule.dropFirst(2), into: &wildcardRules)
      } else {
        Self.insert(rule, into: &normalRules)
      }
    }
  }

  private static func insert(_ rule: Substring, into rules: inout Set<String>) {
    guard let domain = asciiDomain(rule) else { return }

    rules.insert(domain)
  }

  /// The public suffix of `domain`, an ASCII domain as a URL's host holds
  /// it (lowercase, IDNA applied). A domain no rule matches has its last
  /// label as its public suffix (the implicit `*` rule). A trailing dot is
  /// kept on the result, as the URL Standard's "public suffix" does.
  public func publicSuffix(of domain: String) -> String {
    guard !domain.hasSuffix(".") else { return publicSuffix(of: String(domain.dropLast())) + "." }

    let labels = domain.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
    let suffixes = labels.indices.map { labels[$0...].joined(separator: ".") }

    if let exception = suffixes.firstIndex(where: exceptionRules.contains) {
      return labels[(exception + 1)...].joined(separator: ".")
    }
    for (index, suffix) in suffixes.enumerated() {
      if normalRules.contains(suffix) {
        return suffix
      }
      if index + 1 < suffixes.count, wildcardRules.contains(suffixes[index + 1]) {
        return suffix
      }
    }
    return labels.last ?? domain
  }

  /// Whether `domain` is itself a public suffix.
  public func isPublicSuffix(_ domain: String) -> Bool {
    publicSuffix(of: domain) == domain
  }

  /// The public suffix of `domain` and the label before it, or nil when
  /// `domain` is a public suffix.
  /// https://url.spec.whatwg.org/#host-registrable-domain
  public func registrableDomain(of domain: String) -> String? {
    let suffix = publicSuffix(of: domain)
    guard suffix != domain, domain.count > suffix.count + 1 else { return nil }

    let label = domain.dropLast(suffix.count + 1).split(separator: ".").last ?? ""
    return label + "." + suffix
  }

  /// `rule` as a URL's host would hold it: ASCII, lowercase, IDNA applied.
  private static func asciiDomain(_ rule: Substring) -> String? {
    guard rule.unicodeScalars.contains(where: { !$0.isASCII }) else { return rule.lowercased() }
    guard case .domain(let domain) = WebURL("http://" + rule + "/")?.host else { return nil }

    return domain
  }
}
