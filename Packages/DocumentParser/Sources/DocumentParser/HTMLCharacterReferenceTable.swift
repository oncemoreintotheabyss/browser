import HTMLParser
import XMLSyntax

/// HTMLParser's named character references, which XMLSyntax gives a document whose public
/// identifier is one of the XHTML or MathML ones, as the HTML Standard's XML parser says.
/// The table stays HTMLParser's; this only hands its lookup across.
///
/// https://html.spec.whatwg.org/multipage/xhtml.html#parsing-xhtml-documents
struct HTMLCharacterReferenceTable: XMLNamedCharacterReferences {
  func characters(named name: String) -> String? {
    HTMLNamedCharacterReferences.characters(named: name)
  }
}
