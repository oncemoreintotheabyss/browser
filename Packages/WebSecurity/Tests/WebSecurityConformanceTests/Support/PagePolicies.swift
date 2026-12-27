import DOM
import Foundation
import WebSecurity
import WebURL

/// A page's Content Security Policies, as a page run through `WPTTestharness` has them: those
/// its `.headers` file gives its response, and those its
/// `<meta http-equiv="Content-Security-Policy">` elements deliver, read each time a check asks.
struct PagePolicies {
  private let headerPolicies: [ContentSecurityPolicy]

  /// The policies of the page's `.headers` file, beside the page, when it has one.
  init(headersFile: URL) {
    let text = (try? String(contentsOf: headersFile, encoding: .utf8)) ?? ""
    let fields = text.split(whereSeparator: \.isNewline).compactMap { line in
      line.firstIndex(of: ":").map { colon in
        (
          name: line[..<colon].trimmingCharacters(in: .whitespaces).lowercased(),
          value: line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        )
      }
    }
    let values = { (name: String) in fields.filter { $0.name == name }.map(\.value) }
    headerPolicies =
      CSPList(
        contentSecurityPolicy: values("content-security-policy"),
        contentSecurityPolicyReportOnly: values("content-security-policy-report-only"),
        responseURL: WebURL("http://web-platform.test:8000/")!
      ).policies
  }

  /// Whether the page's `.headers` file delivers a policy, enforced or report-only.
  var hasHeaderPolicies: Bool { !headerPolicies.isEmpty }

  /// The document's CSP list:the response's policies, then its `<meta>` elements'.
  func list(of document: NodeID, in tree: DOMTree) -> CSPList {
    let metaPolicies = tree.elements(withTagName: "meta", in: document).compactMap { meta in
      let equiv = tree.attribute(localName: "http-equiv", namespace: nil, of: meta)
      guard equiv?.lowercased() == "content-security-policy",
        let content = tree.attribute(localName: "content", namespace: nil, of: meta)
      else { return nil as ContentSecurityPolicy? }
      return ContentSecurityPolicy(parsingMetaContent: content)
    }
    let origin = (WebURL(tree.url(of: document)) ?? WebURL("about:blank")!).origin
    return CSPList(policies: headerPolicies + metaPolicies, selfOrigin: origin)
  }
}
