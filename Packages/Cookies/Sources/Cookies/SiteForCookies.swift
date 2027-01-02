public import WebURL

extension WebURL.Origin {
  /// HTML's "site for cookies" of a document: the origin of its top-level document, or an
  /// opaque origin, same-site with nothing, when it or a document it is framed in is on
  /// another site.
  ///
  /// - Parameter origins: the origins of the document and of those it is framed in, its
  ///   parent's next and the top-level one's last. A top-level document has only its own.
  ///
  /// HTML compares each document with its parent, which finds another site exactly when one of
  /// them is on another site than the top-level one. A sandboxed document's opaque origin is
  /// on no site.
  ///
  /// https://html.spec.whatwg.org/multipage/webappapis.html#concept-settings-object-site-for-cookies
  /// https://html.spec.whatwg.org/multipage/browsers.html#concept-document-has-cross-site-ancestor
  public static func siteForCookies(
    ofDocumentWithOrigins origins: [WebURL.Origin], publicSuffixList: PublicSuffixList = .bundled
  ) -> WebURL.Origin {
    guard let topLevelOrigin = origins.last,
      let topLevelSite = Site(topLevelOrigin, publicSuffixList: publicSuffixList),
      origins.allSatisfy({ Site($0, publicSuffixList: publicSuffixList) == topLevelSite })
    else { return .opaque }
    return topLevelOrigin
  }
}
