import Cookies
import WebSecurity
public import WebURL

extension RequestClient {
  /// Sets what depends on the documents the client is framed in, from its own origin and
  /// `ancestorOrigins`, its parent's first and the top-level document's last (none for a
  /// top-level document): its top-level origin, whether its site for cookies is opaque, and
  /// whether it prohibits mixed content.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#concept-document-has-cross-site-ancestor
  /// https://w3c.github.io/webappsec-mixed-content/#categorize-settings-object
  public mutating func setAncestorOrigins(_ ancestorOrigins: [WebURL.Origin]) {
    topLevelOrigin = ancestorOrigins.last ?? origin
    let siteForCookies = WebURL.Origin.siteForCookies(
      ofDocumentWithOrigins: [origin] + ancestorOrigins)
    hasCrossSiteAncestor = !ancestorOrigins.isEmpty && Site(siteForCookies) == nil
    mixedContent = MixedContent(
      clientOrigin: origin, ancestorOrigins: ancestorOrigins,
      userAllowsMixedContent: mixedContent.userAllowsMixedContent,
      trustworthiness: mixedContent.trustworthiness)
  }
}
