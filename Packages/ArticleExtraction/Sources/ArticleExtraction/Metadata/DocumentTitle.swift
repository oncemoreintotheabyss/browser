import DOM

/// The page's `title` element, which often names the site as well as the article.
struct DocumentTitle {
  /// The whole text of the element.
  let text: String?

  init(of page: Page) {
    // `title` is also an element of SVG, where it names a picture.
    text =
      page.tree.dom.elements(withTagName: "title", in: page.document)
      .first { page.tree.dom.namespaceURI(of: $0) == .htmlNamespace }
      .flatMap { page.tree.dom.textContent(of: $0) }?
      .nonEmptyText
  }

  /// The title without the last part that a vertical bar or an en dash sets off, when that
  /// part is no longer than what comes before it.
  ///
  /// `decisions/the-site-s-name-in-a-title.md` says why only those two.
  var withoutSiteName: String? {
    guard let text else { return nil }
    let separators = [" | ", " – "].compactMap { text.lastRange(of: $0) }
    guard let last = separators.max(by: { $0.lowerBound < $1.lowerBound }) else { return text }
    let title = text[..<last.lowerBound]
    return title.count >= text[last.upperBound...].count ? String(title) : text
  }
}

extension String {
  fileprivate func lastRange(of separator: String) -> Range<String.Index>? {
    ranges(of: separator).last
  }
}
