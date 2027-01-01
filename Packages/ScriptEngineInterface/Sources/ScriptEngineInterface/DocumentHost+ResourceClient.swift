extension DocumentHost {
  /// The host's document as the client of the requests its window makes: its URL, its
  /// referrer policy, its ancestors' origins, and for a srcdoc document its about base URL,
  /// its parent's, as the URL its referrer comes from. Nil until the host has a document.
  public var resourceClient: ResourceClient? {
    guard let document else { return nil }
    let dom = tree.dom
    let url = dom.url(of: document)
    return ResourceClient(
      url: url, referrerPolicy: referrerPolicy,
      srcdocAncestorURL: url == "about:srcdoc" ? dom.aboutBaseURL(of: document) : nil,
      ancestorOrigins: ancestorOrigins)
  }
}
