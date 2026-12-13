import Fetch
import WebSecurity
import WebURL

extension RequestClient {
  /// The client of a top-level document at `url` whose response had `headers`: its CSP list
  /// from the `Content-Security-Policy` and `Content-Security-Policy-Report-Only` field lines,
  /// then `metaPolicies` (from its `<meta http-equiv>` elements), its referrer policy from
  /// `metaReferrerPolicy` (its `<meta name=referrer>`) or else `Referrer-Policy`, and the
  /// insecure requests policy its CSP list gives it. Its mixed
  /// content state is a top-level client's of its origin.
  ///
  /// Not yet: a nested document's inherited state.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#creating-a-policy-container-from-a-fetch-response
  static func document(
    at url: WebURL, headers: HeaderList, metaPolicies: [ContentSecurityPolicy] = [],
    metaReferrerPolicy: ReferrerPolicy? = nil
  ) -> RequestClient {
    var cspList = CSPList(
      contentSecurityPolicy: fieldLines(named: "Content-Security-Policy", in: headers),
      contentSecurityPolicyReportOnly: fieldLines(
        named: "Content-Security-Policy-Report-Only", in: headers),
      responseURL: url
    )
    cspList.policies += metaPolicies
    return RequestClient(
      creationURL: url,
      referrerPolicy: metaReferrerPolicy ?? ReferrerPolicy(header: headers),
      cspList: cspList,
      insecureRequestsPolicy: InsecureRequestsPolicy(cspList: cspList, url: url)
    )
  }

  /// Each value of the field `name`, uncombined, in order: CSP splits each one on commas.
  private static func fieldLines(named name: String, in headers: HeaderList) -> [String] {
    headers.filter { $0.name.lowercased() == name.lowercased() }.map(\.value)
  }
}
