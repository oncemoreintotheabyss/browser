import DOM

/// One of a document's stylesheets before it is loaded: a `style`
/// element's text or a `link` element's URL, and the element's `media`
/// attribute, which limits it once loaded.
struct PendingStylesheet: Sendable {
  enum Source: Hashable, Sendable {
    case link(String)
    case text(String)
  }

  var source: Source
  var media: String?
  /// The parent of the `style` or `link` element, the root of the
  /// stylesheet's implicit scopes.
  var ownerParent: NodeID?
}

extension PendingStylesheet.Source {
  /// The stylesheet with its `@import`s loaded through `loader`, or nil
  /// when a linked stylesheet fails to load.
  func load(with loader: any StylesheetLoading) async -> Stylesheet? {
    switch self {
    case .link(let href):
      guard let fetched = await loader.loadStylesheet(url: href, baseURL: nil) else { return nil }
      return await Stylesheet.load(
        parsing: fetched.text, origin: .author, url: fetched.url, loader: loader)
    case .text(let text):
      return await Stylesheet.load(parsing: text, origin: .author, url: nil, loader: loader)
    }
  }

  /// What there is of the stylesheet when nothing is loaded for it: a `style` element's
  /// rules, and nothing of a linked one.
  var withoutLoading: Stylesheet? {
    switch self {
    case .link: nil
    case .text(let text): Stylesheet(parsing: text, origin: .author)
    }
  }
}
