/// The HTML Standard's named character references, which a document whose document type
/// declaration has one of the XHTML or MathML public identifiers gets as if its external subset
/// declared them (https://html.spec.whatwg.org/multipage/xhtml.html#parsing-xhtml-documents),
/// so `&nbsp;` works in XHTML.
///
/// XMLSyntax never loads that DTD and keeps no copy of the table: the consumer supplies
/// HTMLParser's.
public protocol XMLNamedCharacterReferences: Sendable {
  /// What the reference `&name;` stands for, or `nil` when the table has no such name.
  func characters(named name: String) -> String?
}

/// The public identifiers whose documents get the named character references.
enum XMLHTMLPublicIdentifiers {
  static let all: Set<String> = [
    "-//W3C//DTD MathML 2.0//EN",
    "-//W3C//DTD XHTML 1.0 Frameset//EN",
    "-//W3C//DTD XHTML 1.0 Strict//EN",
    "-//W3C//DTD XHTML 1.0 Transitional//EN",
    "-//W3C//DTD XHTML 1.1 plus MathML 2.0 plus SVG 1.1//EN",
    "-//W3C//DTD XHTML 1.1 plus MathML 2.0//EN",
    "-//W3C//DTD XHTML 1.1//EN",
    "-//W3C//DTD XHTML Basic 1.0//EN",
    "-//WAPFORUM//DTD XHTML Mobile 1.0//EN",
    "-//WAPFORUM//DTD XHTML Mobile 1.1//EN",
    "-//WAPFORUM//DTD XHTML Mobile 1.2//EN",
  ]
}
