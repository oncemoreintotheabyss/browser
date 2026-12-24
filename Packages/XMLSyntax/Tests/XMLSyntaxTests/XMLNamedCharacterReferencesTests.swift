import Foundation
import Testing
import XMLDecoding
import XMLSyntax

/// A few of the HTML Standard's named character references, standing in for HTMLParser's
/// table, which DocumentParser supplies.
struct FakeNamedCharacterReferences: XMLNamedCharacterReferences {
  func characters(named name: String) -> String? {
    ["LT": "<", "copy": "\u{A9}", "nbsp": "\u{A0}"][name]
  }
}

@Suite struct XMLNamedCharacterReferencesTests {
  static func root(_ path: String) throws -> (text: String, attributes: [XMLAttribute]) {
    let data = try Data(contentsOf: XMLReaderTests.fixtures.appending(path: path))
    var reader = XMLReader(
      decoded: XMLDocumentDecoder(bytes: data).decoded,
      namedCharacterReferences: FakeNamedCharacterReferences())
    var text = ""
    var attributes: [XMLAttribute] = []
    while let token = try reader.nextToken() {
      switch token {
      case .startTag(let tag): attributes = tag.attributes
      case .text(let content): text += content
      default: break
      }
    }
    return (text.trimmingCharacters(in: .newlines), attributes)
  }

  @Test func anXHTMLPublicIdentifierDeclaresThem() throws {
    let root = try Self.root("WellFormed/xhtml-character-references.xhtml")
    #expect(root.text == "a\u{A0}b<declared")
    #expect(root.attributes.last?.value == "a\u{A0}b")
  }

  @Test func anotherPublicIdentifierDoesNot() throws {
    let root = try Self.root("WellFormed/other-public-identifier.xml")
    #expect(root.text == "ab")
  }
}
