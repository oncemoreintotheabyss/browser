import DOM

/// The page's document base URLs, which an engine's bindings resolve a document's relative
/// URLs against: the frozen base URL of the document's first `base` element with an `href`,
/// or its fallback base URL when it has none.
///
/// The page owns the algorithm (HTML's, over its URL parser); the engine asks each time it
/// resolves a URL, so a `base` element a script adds, changes, or removes counts at once.
///
/// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#document-base-url
@MainActor
public protocol DocumentBaseURLs: AnyObject {
  /// The document base URL of `node`'s node document in `tree`, serialized. Any node stands
  /// for its node document.
  func baseURL(of node: NodeID, in tree: DOMTree) -> String
}
