import Infra
import WebURL

/// HTML's `X-Frame-Options` check, which the document layer runs on a navigation response
/// before it creates a child navigable's document, beside CSP's `frame-ancestors`.
///
/// https://html.spec.whatwg.org/multipage/document-lifecycle.html#the-x-frame-options-header
public enum XFrameOptions {
  /// Check a navigation response's adherence to `X-Frame-Options`: may the response, whose
  /// document would have `destinationOrigin`, be shown in its navigable?
  ///
  /// - Parameters:
  ///   - values: the response's `X-Frame-Options` values, got, decoded, and split (Fetch's
  ///     `getDecodeAndSplit`); nil when it has none.
  ///   - cspList: the response's CSP list; an enforced `frame-ancestors` directive replaces this
  ///     check.
  ///   - containerOrigins: the navigable's container document's origin, then that document's
  ///     container document's, and so on up; empty for a top-level navigable.
  public static func allowsFraming(
    values: [String]?,
    cspList: CSPList,
    destinationOrigin: WebURL.Origin,
    containerOrigins: [WebURL.Origin]
  ) -> Bool {
    guard !containerOrigins.isEmpty else { return true }

    let overridden = cspList.policies.contains { policy in
      policy.disposition == .enforce && policy.contains("frame-ancestors")
    }
    guard !overridden else { return true }

    var options: [String] = []
    for value in values ?? [] where !options.contains(value.asciiLowercased()) {
      options.append(value.asciiLowercased())
    }
    let known: Set = ["deny", "allowall", "sameorigin"]
    if options.count > 1 {
      return !options.contains(where: known.contains)
    }
    switch options.first {
    case "deny":
      return false
    case "sameorigin":
      return containerOrigins.allSatisfy { Origins.isSameOrigin($0, destinationOrigin) }
    default:
      return true
    }
  }
}
