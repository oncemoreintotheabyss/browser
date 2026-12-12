import DOM
import WebURL

extension HTMLHyperlinkElementUtils {
  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-pathname
  public func pathname(in tree: DOMTree) -> String {
    url(in: tree)?.attributes.pathname ?? ""
  }

  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-pathname
  public func setPathname(_ value: String, in tree: inout DOMTree) {
    change(in: &tree, unless: \.hasOpaquePath) { $0.pathname = value }
  }

  /// `?` and the query, or the empty string when it is missing or empty.
  ///
  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-search
  public func search(in tree: DOMTree) -> String {
    url(in: tree)?.attributes.search ?? ""
  }

  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-search
  public func setSearch(_ value: String, in tree: inout DOMTree) {
    change(in: &tree) { $0.search = value }
  }

  /// `#` and the fragment, or the empty string when it is missing or empty.
  ///
  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-hash
  public func hash(in tree: DOMTree) -> String {
    url(in: tree)?.attributes.hash ?? ""
  }

  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-hash
  public func setHash(_ value: String, in tree: inout DOMTree) {
    change(in: &tree) { $0.hash = value }
  }
}
