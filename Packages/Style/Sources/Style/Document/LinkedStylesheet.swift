import DOM

/// Which `link` elements bring a stylesheet: HTML Standard, section
/// 4.6.7.20, "Link type stylesheet", with section 4.2.4's `link` element.
enum LinkedStylesheet {
  /// The URL to fetch, as written, when `element` is an HTML `link` whose
  /// `rel` has the keyword `stylesheet` (ASCII case-insensitive, among
  /// keywords split at ASCII white space) and not `alternate`, which is an
  /// alternative stylesheet and off until chosen; that is not `disabled`;
  /// whose `href` is not empty; and whose `type`, if given, is `text/css`.
  static func href(of element: NodeID, in tree: DOMTree) -> String? {
    guard tree.localName(of: element) == "link", tree.namespaceURI(of: element) == Namespace.html,
      let rel = tree.attribute(localName: "rel", namespace: nil, of: element),
      let href = tree.attribute(localName: "href", namespace: nil, of: element),
      !href.isEmpty,
      tree.attribute(localName: "disabled", namespace: nil, of: element) == nil
    else { return nil }
    let keywords = Set(
      rel.split(whereSeparator: { [" ", "\t", "\n", "\u{0C}", "\r"].contains($0) })
        .map { String($0).asciiLowercased() })
    guard keywords.contains("stylesheet"), !keywords.contains("alternate") else { return nil }
    if let type = tree.attribute(localName: "type", namespace: nil, of: element),
      !type.isEmpty, type.asciiLowercased() != "text/css"
    {
      return nil
    }
    return href
  }
}
