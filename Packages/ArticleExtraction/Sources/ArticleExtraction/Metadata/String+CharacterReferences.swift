import DocumentParser

extension String {
  /// This text with its character references decoded.
  ///
  /// The parser has decoded the page's attributes once already. Some pages escape them
  /// twice, so what is left is `&amp;` where the page means `&`, and a reader never wants to
  /// see that.
  var decodingCharacterReferences: String {
    guard contains("&") else { return self }
    // A `title` element holds text with character references and no tags.
    var tree = DocumentTree()
    let document = tree.parseDocument("<title></title>")
    guard let title = tree.dom.elements(withTagName: "title", in: document).first else {
      return self
    }
    tree.parseFragment(self, into: title)
    return tree.dom.textContent(of: title) ?? self
  }
}
