import Fetch
import Foundation
import WebSecurity
import WebURL

/// The response headers wptserve serves a test page with, from the `.headers` file beside it
/// (wptserve's static handler: one `Name: value` field per line), and the policy container
/// they give the page: its referrer policy and its CSP list.
struct WPTPageHeaders {
  let headerList: HeaderList

  /// The headers of the page at `path` in `wptFolder`; none when it has no `.headers` file.
  init(path: String, wptFolder: URL) {
    let file = wptFolder.appending(path: path + ".headers")
    let text = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
    let fields = text.split(whereSeparator: \.isNewline).compactMap { line -> Header? in
      guard let colon = line.firstIndex(of: ":") else { return nil }
      let name = line[..<colon].trimmingCharacters(in: .whitespaces)
      let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
      return Header(name: name, value: value)
    }
    headerList = HeaderList(fields)
  }

  /// The page's client for its fetches, at `pageURL`, with the referrer policy and the CSP
  /// list its headers give it; a `<meta name="referrer">`'s `metaReferrerPolicy`, parsed
  /// after the headers, replaces theirs.
  func client(pageURL: WebURL, metaReferrerPolicy: ReferrerPolicy? = nil) -> RequestClient {
    let cspList = CSPList(
      contentSecurityPolicy: values("Content-Security-Policy"),
      contentSecurityPolicyReportOnly: values("Content-Security-Policy-Report-Only"),
      responseURL: pageURL)
    let referrerPolicy = metaReferrerPolicy ?? ReferrerPolicy(header: headerList)
    return RequestClient(creationURL: pageURL, referrerPolicy: referrerPolicy, cspList: cspList)
  }

  private func values(_ name: String) -> [String] {
    headerList.filter { $0.name.lowercased() == name.lowercased() }.map(\.value)
  }
}
