import Fetch
import Foundation
import HTMLParser

/// The referrer policy a test page's `<meta name="referrer">` sets, read from the page's
/// markup with the HTML tokenizer: the last such element whose `content` is a policy, as each
/// one parsed sets the policy container's referrer policy again.
///
/// https://html.spec.whatwg.org/multipage/semantics.html#meta-referrer
enum WPTPageMetaReferrer {
  /// The policy of the page at `path` in `wptFolder`; nil for a script test, a page without
  /// one, or one whose `content` is not a policy.
  static func policy(path: String, wptFolder: URL) -> ReferrerPolicy? {
    guard path.hasSuffix(".html") || path.hasSuffix(".htm"),
      let markup = try? String(contentsOf: wptFolder.appending(path: path), encoding: .utf8)
    else { return nil }
    var tokenizer = HTMLTokenizer(markup)
    var policy: ReferrerPolicy?
    while let token = tokenizer.nextToken() {
      guard case .startTag("meta", let attributes, _) = token else { continue }
      let value = { (name: String) in attributes.first { $0.name == name }?.value }
      guard value("name")?.lowercased() == "referrer",
        let content = value("content")?.lowercased(),
        let parsed = ReferrerPolicy(rawValue: content), parsed != .none
      else { continue }
      policy = parsed
    }
    return policy
  }
}
