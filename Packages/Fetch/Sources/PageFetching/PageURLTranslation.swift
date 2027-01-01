public import WebURL

/// Where a page's requests really go, when it is not where the page says: each URL of a request
/// on its way out, and each URL of a response on its way back. Tests serve a page's hosts on
/// ports of their own; the app changes nothing.
public struct PageURLTranslation: Sendable {
  let outgoing: @Sendable (WebURL) -> WebURL
  let incoming: @Sendable (WebURL) -> WebURL

  public init(
    outgoing: @escaping @Sendable (WebURL) -> WebURL,
    incoming: @escaping @Sendable (WebURL) -> WebURL
  ) {
    self.outgoing = outgoing
    self.incoming = incoming
  }

  /// Every URL as it is.
  public static let none = PageURLTranslation(outgoing: { $0 }, incoming: { $0 })
}
