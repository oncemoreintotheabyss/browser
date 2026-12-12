import TextEncoding

/// The character encoding declaration of a `meta` element: the "in head" insertion mode's
/// rules for a `meta` start tag.
///
/// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inhead
enum MetaDeclaration {
  /// Steps 1 and 2 of the rules for a `meta` start tag, for a `meta` whose attribute values
  /// `attribute` looks up by name: a `charset` attribute that names an encoding, or else
  /// `http-equiv="Content-Type"` with a `content` that names one.
  static func declaredEncoding(attribute: (String) -> String?) -> Encoding? {
    if let charset = attribute("charset"), let encoding = Encoding(label: charset) {
      return encoding
    }
    guard let httpEquiv = attribute("http-equiv"),
      ASCII.lowercased(httpEquiv) == "content-type",
      let content = attribute("content")
    else { return nil }
    return MetaContentCharset.encoding(in: content)
  }
}
