/// A start tag as tree construction handles it: the tokenizer's start tag, plus where it was
/// found. Tree construction also makes its own (`<image>` becomes `<img>`, `</br>` becomes
/// `<br>`), which is why this is not the tokenizer's token.
struct StartTag: Sendable {
  var name: String
  var attributes: [HTMLAttribute] = []
  var isSelfClosing = false
  var position: HTMLSourcePosition?

  /// The value of the attribute called `name`, or `nil` when the tag has no such attribute.
  func attribute(named name: String) -> String? {
    attributes.first { $0.name == name }?.value
  }

  /// The attributes as they go on an HTML element: no namespaces, no adjustments.
  var treeAttributes: [HTMLTreeAttribute] {
    attributes.map { HTMLTreeAttribute(localName: $0.name, value: $0.value) }
  }
}

/// A token as the insertion modes see it.
enum TreeToken: Sendable {
  case character(Unicode.Scalar)
  case comment(String)
  case doctype(HTMLDoctype)
  case endOfFile
  case endTag(String)
  case processingInstruction(target: String, data: String)
  case startTag(StartTag)
}

extension Unicode.Scalar {
  /// Tab, line feed, form feed, carriage return, or space: the characters tree construction
  /// treats as whitespace. A carriage return can only come from a character reference.
  var isTreeConstructionWhitespace: Bool { isHTMLWhitespace || self == "\r" }
}
