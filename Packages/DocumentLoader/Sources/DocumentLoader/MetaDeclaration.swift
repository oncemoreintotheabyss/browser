import DOM
import DocumentParser
import TextEncoding

/// The character encoding declarations the tree builder acts on: the "in head" insertion
/// mode's rules for a `meta` start tag, which every HTML `meta` element the parser makes goes
/// through (the other insertion modes defer to them).
///
/// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inhead
enum MetaDeclaration {
  /// The encoding declared by the first HTML `meta` element in tree order, template contents
  /// included where their `template` is, that declares one; `nil` when none does.
  ///
  /// Tree order stands in for the order the parser made the elements, which differs only when
  /// a `meta` is foster-parented out of a table after another `meta` inside it.
  static func firstEncoding(in tree: DocumentTree, document: NodeID) -> Encoding? {
    var pending = [document]
    while let node = pending.popLast() {
      if let encoding = declaredEncoding(of: node, in: tree.dom) { return encoding }
      var children = tree.dom.children(of: node)
      if let contents = tree.templateContents(of: node) {
        children = [contents] + children
      }
      pending.append(contentsOf: children.reversed())
    }
    return nil
  }

  /// Steps 1 and 2 of the rules for a `meta` start tag: a `charset` attribute that names an
  /// encoding, or else `http-equiv="Content-Type"` with a `content` that names one.
  static func declaredEncoding(of element: NodeID, in dom: DOMTree) -> Encoding? {
    guard dom.kind(of: element) == .element, dom.namespaceURI(of: element) == Namespace.html,
      dom.localName(of: element) == "meta"
    else { return nil }
    if let charset = dom.attribute("charset", of: element), let encoding = Encoding(label: charset)
    {
      return encoding
    }
    guard let httpEquiv = dom.attribute("http-equiv", of: element),
      MIMETypeParser.asciiLowercased(httpEquiv) == "content-type",
      let content = dom.attribute("content", of: element)
    else { return nil }
    return MetaContentCharset.encoding(in: content)
  }
}
