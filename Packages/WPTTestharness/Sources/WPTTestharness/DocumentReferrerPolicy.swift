import DOM
import Foundation

/// The referrer policy a document's policy container gets from its response's
/// `Referrer-Policy` header and from its `<meta name="referrer">` elements.
///
/// https://w3c.github.io/webappsec-referrer-policy/#parse-referrer-policy-from-header
/// https://html.spec.whatwg.org/multipage/semantics.html#meta-referrer
enum DocumentReferrerPolicy {
  /// The Referrer Policy tokens other than the empty string.
  ///
  /// https://w3c.github.io/webappsec-referrer-policy/#referrer-policies
  static let tokens: Set = [
    "no-referrer",
    "no-referrer-when-downgrade",
    "origin",
    "origin-when-cross-origin",
    "same-origin",
    "strict-origin",
    "strict-origin-when-cross-origin",
    "unsafe-url",
  ]

  /// The legacy keywords a `<meta name="referrer">` still accepts, and the policies they
  /// stand for.
  static let legacyKeywords = [
    "always": "unsafe-url",
    "default": "strict-origin-when-cross-origin",
    "never": "no-referrer",
    "origin-when-crossorigin": "origin-when-cross-origin",
  ]

  /// "Parse a referrer policy from a Referrer-Policy header": the last of the header values'
  /// comma-separated tokens that is a policy, or the empty string, also when any of them has
  /// a character other than a letter or `-`, which the header's grammar does not allow.
  static func fromHeader(_ values: [String]) -> String {
    let candidates = values.joined(separator: ",").split(separator: ",")
    let trimmed = candidates.map { $0.trimmingCharacters(in: [" ", "\t"]) }
    guard trimmed.allSatisfy({ $0.allSatisfy { ($0.isASCII && $0.isLetter) || $0 == "-" } })
    else { return "" }
    return trimmed.last { tokens.contains($0) } ?? ""
  }

  /// The policy a `<meta name="referrer">` with `content` sets: its value in ASCII lowercase,
  /// or the policy a legacy keyword stands for; nil when it is neither.
  static func fromMeta(content: String) -> String? {
    let value = content.lowercased()
    if let policy = legacyKeywords[value] { return policy }
    return tokens.contains(value) ? value : nil
  }

  /// The policy the `<meta name="referrer">` elements in `document` set, each in tree order
  /// replacing the last, starting from `policy`.
  static func applyingMetaElements(in document: NodeID, of dom: DOMTree, to policy: String)
    -> String
  {
    dom.elements(withTagName: "meta", in: document).reduce(policy) { policy, meta in
      guard dom.attribute("name", of: meta)?.lowercased() == "referrer",
        let content = dom.attribute("content", of: meta),
        let metaPolicy = fromMeta(content: content)
      else { return policy }
      return metaPolicy
    }
  }
}
