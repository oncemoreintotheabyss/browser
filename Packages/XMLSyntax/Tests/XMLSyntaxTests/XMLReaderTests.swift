import Foundation
import Testing
import XMLSyntax

@Suite struct XMLReaderTests {
  static let fixtures = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
    .appending(path: "Fixtures")

  static func text(_ path: String) throws -> String {
    try String(contentsOf: fixtures.appending(path: path), encoding: .utf8)
  }

  static func tokens(_ path: String) throws -> [XMLToken] {
    var reader = XMLReader(try text(path))
    var tokens: [XMLToken] = []
    while let token = try reader.nextToken() { tokens.append(token) }
    return tokens
  }

  @Test func readsEveryKindOfToken() throws {
    let tokens = try Self.tokens("WellFormed/every-token.xml")
    let expected: [XMLToken] = [
      .declaration(XMLDeclaration(version: "1.0", encoding: "UTF-8", standalone: true)),
      .text("\n"),
      .comment(" a comment "),
      .text("\n"),
      .processingInstruction(target: "stylesheet", data: "href=\"a.css\""),
      .text("\n"),
      .startTag(
        XMLStartTag(
          name: "root",
          attributes: [
            XMLAttribute(name: "lang", value: "en"),
            XMLAttribute(name: "title", value: "a&b  c"),
          ])),
      .text("\n  text <\u{E9}>"),
      .startTag(XMLStartTag(name: "empty", isEmpty: true)),
      .cdataSection("<raw>"),
      .text("\n"),
      .endTag(name: "root"),
      .text("\n"),
      .endOfFile,
    ]
    #expect(tokens == expected)
  }

  @Test func resolvesNamespaces() throws {
    let svg = "http://www.w3.org/2000/svg"
    let xlink = "http://www.w3.org/1999/xlink"
    let xmlns = "http://www.w3.org/2000/xmlns/"
    let tokens = try Self.tokens("WellFormed/namespaces.xml")
    let expected: [XMLToken] = [
      .startTag(
        XMLStartTag(
          name: "svg", namespace: svg,
          attributes: [
            XMLAttribute(name: "xmlns", namespace: xmlns, value: svg),
            XMLAttribute(name: "xmlns:xlink", namespace: xmlns, value: xlink),
          ])),
      .startTag(
        XMLStartTag(
          name: "use", namespace: svg,
          attributes: [
            XMLAttribute(name: "xlink:href", namespace: xlink, value: "#a"),
            XMLAttribute(
              name: "xml:lang", namespace: "http://www.w3.org/XML/1998/namespace", value: "en"),
            XMLAttribute(name: "id", value: "b"),
          ], isEmpty: true)),
      .startTag(
        XMLStartTag(
          name: "p", attributes: [XMLAttribute(name: "xmlns", namespace: xmlns, value: "")],
          isEmpty: true)),
      .endTag(name: "svg"),
      .text("\n"),
      .endOfFile,
    ]
    #expect(tokens == expected)
  }

  @Test func readsTheInternalSubset() throws {
    let tokens = try Self.tokens("WellFormed/internal-subset.xml")
    let documentType = XMLDocumentType(
      name: "doc", publicIdentifier: "-//Example//DTD Doc 1.0//EN", systemIdentifier: "doc.dtd")
    #expect(tokens.contains(.documentType(documentType)))
    #expect(tokens.last == .endOfFile)
  }

  @Test func expandsEntities() throws {
    let tokens = try Self.tokens("WellFormed/entities.xml").drop { token in
      if case .documentType = token { return false }
      return true
    }
    let expected: [XMLToken] = [
      .documentType(XMLDocumentType(name: "doc")),
      .text("\n"),
      .startTag(
        XMLStartTag(name: "doc", attributes: [XMLAttribute(name: "title", value: "Hello World\t!")])
      ),
      .startTag(XMLStartTag(name: "b")),
      .text("World"),
      .endTag(name: "b"),
      .text(" text &"),
      .endTag(name: "doc"),
      .text("\n"),
      .endOfFile,
    ]
    #expect(Array(tokens) == expected)
  }

  @Test func appliesAttributeDeclarations() throws {
    let svg = "http://www.w3.org/2000/svg"
    let tokens = try Self.tokens("WellFormed/attribute-defaults.xml")
    let expected = XMLStartTag(
      name: "svg", namespace: svg,
      attributes: [
        XMLAttribute(name: "id", value: "x"),
        XMLAttribute(name: "version", value: " 2 "),
        XMLAttribute(name: "xmlns", namespace: "http://www.w3.org/2000/xmlns/", value: svg),
        XMLAttribute(name: "class", value: "a b"),
      ], isEmpty: true)
    #expect(tokens.contains(.startTag(expected)))
  }

  struct ErrorCase: Sendable, CustomStringConvertible {
    var file: String
    var code: XMLSyntaxErrorCode
    var position: XMLSourcePosition
    var description: String { file }
  }

  static let errorCases: [ErrorCase] = [
    ErrorCase(
      file: "cdata-end-in-text.xml", code: .cdataSectionEndInText,
      position: XMLSourcePosition(line: 1, column: 6, offset: 6)),
    ErrorCase(
      file: "double-hyphen-in-comment.xml", code: .invalidComment,
      position: XMLSourcePosition(line: 2, column: 10, offset: 13)),
    ErrorCase(
      file: "duplicate-attribute.xml", code: .duplicateAttribute,
      position: XMLSourcePosition(line: 1, column: 10, offset: 9)),
    ErrorCase(
      file: "entity-not-well-formed.xml", code: .entityNotWellFormed,
      position: XMLSourcePosition(line: 2, column: 4, offset: 36)),
    ErrorCase(
      file: "mismatched-end-tag.xml", code: .mismatchedEndTag,
      position: XMLSourcePosition(line: 2, column: 6, offset: 10)),
    ErrorCase(
      file: "misplaced-declaration.xml", code: .reservedProcessingInstructionTarget,
      position: XMLSourcePosition(line: 2, column: 1, offset: 1)),
    ErrorCase(
      file: "misplaced-document-type.xml", code: .misplacedDocumentType,
      position: XMLSourcePosition(line: 2, column: 1, offset: 5)),
    ErrorCase(
      file: "parameter-entity-in-declaration.xml", code: .parameterEntityInMarkupDeclaration,
      position: XMLSourcePosition(line: 2, column: 15, offset: 28)),
    ErrorCase(
      file: "recursive-parameter-entity.xml", code: .recursiveEntity,
      position: XMLSourcePosition(line: 3, column: 3, offset: 42)),
    ErrorCase(
      file: "second-root-element.xml", code: .contentOutsideRootElement,
      position: XMLSourcePosition(line: 2, column: 1, offset: 5)),
    ErrorCase(
      file: "unclosed-element.xml", code: .unexpectedEndOfFile,
      position: XMLSourcePosition(line: 3, column: 1, offset: 10)),
    ErrorCase(
      file: "undeclared-prefix.xml", code: .undeclaredPrefix,
      position: XMLSourcePosition(line: 2, column: 3, offset: 6)),
    ErrorCase(
      file: "undeclared-entity.xml", code: .undeclaredEntity,
      position: XMLSourcePosition(line: 1, column: 4, offset: 3)),
  ]

  @Test(arguments: errorCases)
  func stopsAtTheFirstError(_ errorCase: ErrorCase) throws {
    var reader = XMLReader(try Self.text("NotWellFormed/\(errorCase.file)"))
    #expect(throws: XMLSyntaxError(code: errorCase.code, position: errorCase.position)) {
      try reader.readToEnd()
    }
    #expect(try reader.nextToken() == nil)
  }
}
