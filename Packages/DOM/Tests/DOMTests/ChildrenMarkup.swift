import DOM

extension DOMTree {
  /// The children of `parent` written out roughly as `innerHTML` would, for
  /// tests ported from web-platform-tests that compare it: an element as
  /// `<name>…</name>`, a comment as `<!--data-->`, text as its data. No
  /// escaping, no attributes.
  func childrenMarkup(of parent: NodeID) -> String {
    children(of: parent).map { child in
      switch kind(of: child) {
      case .element:
        let name = localName(of: child) ?? ""
        return "<\(name)>\(childrenMarkup(of: child))</\(name)>"
      case .comment:
        return "<!--\(data(of: child) ?? "")-->"
      case .cdataSection, .text:
        return data(of: child) ?? ""
      case .document, .documentFragment, .documentType, .processingInstruction:
        return "?"
      }
    }
    .joined()
  }
}
