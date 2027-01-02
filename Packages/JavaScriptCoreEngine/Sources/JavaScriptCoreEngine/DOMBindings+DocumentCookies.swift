import DOM

/// Native functions behind `document.cookie`: `Bindings/DocumentCookie.js` decides whether
/// the document is cookie-averse and converts the value, and the page's
/// ``DocumentCookieAccess`` reads and writes the cookies for the document's URL. Without it,
/// the cookie-string is empty and a write goes nowhere.
///
/// https://html.spec.whatwg.org/multipage/dom.html#dom-document-cookie
extension DOMBindings {
  func installDocumentCookieFunctions() {
    // `documentCookie(url)`: the cookie-string for `url`.
    define("documentCookie") { [unowned self] arguments in
      .string(
        self.host.documentCookies?.cookieString(
          for: arguments.string(0), origins: self.documentOrigins) ?? "")
    }
    // `setDocumentCookie(url, cookieString)`.
    define("setDocumentCookie") { [unowned self] arguments in
      self.host.documentCookies?.receive(
        cookieString: arguments.string(1), for: arguments.string(0), origins: self.documentOrigins)
      return .nothing
    }
  }

  /// The origin of the window's document, then those of the documents it is framed in.
  private var documentOrigins: [DocumentOrigin] {
    guard let document = host.document else { return [] }
    return [host.tree.dom.origin(of: document)] + host.ancestorOrigins
  }
}
