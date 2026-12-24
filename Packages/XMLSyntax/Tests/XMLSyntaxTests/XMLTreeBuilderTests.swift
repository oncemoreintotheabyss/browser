import Foundation
import Testing
import XMLDecoding
import XMLSyntax

@Suite struct XMLTreeBuilderTests {
  static let xhtml = "http://www.w3.org/1999/xhtml"
  static let svg = "http://www.w3.org/2000/svg"

  static func builder(_ path: String) throws -> XMLTreeBuilder {
    let data = try Data(contentsOf: XMLReaderTests.fixtures.appending(path: path))
    return XMLTreeBuilder(decoded: XMLDocumentDecoder(bytes: data).decoded)
  }

  static func events(_ path: String) throws -> [XMLTreeEvent] {
    var builder = try builder(path)
    var events: [XMLTreeEvent] = []
    while let event = try builder.nextEvent() { events.append(event) }
    return events
  }

  static func id(_ rawValue: Int) -> XMLNodeID {
    XMLNodeID(rawValue: rawValue)
  }

  static func position(_ line: Int, _ column: Int, _ offset: Int) -> XMLSourcePosition {
    XMLSourcePosition(line: line, column: column, offset: offset)
  }

  @Test func turnsEveryKindOfTokenIntoEvents() throws {
    let root = XMLElementDescription(
      namespace: nil, prefix: nil, localName: "root",
      attributes: [
        XMLTreeAttribute(namespace: nil, prefix: nil, localName: "lang", value: "en"),
        XMLTreeAttribute(namespace: nil, prefix: nil, localName: "title", value: "a&b  c"),
      ],
      position: Self.position(4, 1, 103))
    let empty = XMLElementDescription(
      namespace: nil, prefix: nil, localName: "empty", position: Self.position(5, 22, 165))
    let expected: [XMLTreeEvent] = [
      .insertComment(" a comment ", into: .document),
      .insertProcessingInstruction(target: "stylesheet", data: "href=\"a.css\"", into: .document),
      .createElement(Self.id(1), root),
      .insert(Self.id(1), into: .document),
      .insertText("\n  text <\u{E9}>", into: Self.id(1)),
      .createElement(Self.id(2), empty),
      .insert(Self.id(2), into: Self.id(1)),
      .closeElement(Self.id(2)),
      .insertCDATASection("<raw>", into: Self.id(1)),
      .insertText("\n", into: Self.id(1)),
      .closeElement(Self.id(1)),
      .finish,
    ]
    #expect(try Self.events("WellFormed/every-token.xml") == expected)
  }

  @Test func splitsNamesAndKeepsNamespaces() throws {
    let xlink = "http://www.w3.org/1999/xlink"
    let xmlNamespace = "http://www.w3.org/XML/1998/namespace"
    let events = try Self.events("WellFormed/namespaces.xml")
    guard case .createElement(_, let use) = events[2] else {
      Issue.record("expected the use element, got \(events[2])")
      return
    }
    #expect(use.namespace == Self.svg)
    #expect(use.prefix == nil)
    #expect(use.localName == "use")
    #expect(
      use.attributes == [
        XMLTreeAttribute(namespace: xlink, prefix: "xlink", localName: "href", value: "#a"),
        XMLTreeAttribute(namespace: xmlNamespace, prefix: "xml", localName: "lang", value: "en"),
        XMLTreeAttribute(namespace: nil, prefix: nil, localName: "id", value: "b"),
      ])
  }

  @Test func mergesTextReadAroundEntityReferences() throws {
    let events = try Self.events("WellFormed/entities.xml")
    let texts = events.compactMap { event -> String? in
      guard case .insertText(let text, _) = event else { return nil }
      return text
    }
    #expect(texts == ["World", " text &"])
  }

  @Test func insertsTheDocumentType() throws {
    let events = try Self.events("WellFormed/xhtml-script.xhtml")
    #expect(
      events.first
        == .insertDocumentType(
          name: "html", publicIdentifier: "-//W3C//DTD XHTML 1.0 Strict//EN",
          systemIdentifier: "http://www.w3.org/TR/xhtml1/DTD/xhtml1-strict.dtd"))
  }

  @Test func runsHTMLAndSVGScriptsAtTheirEndTags() throws {
    let events = try Self.events("WellFormed/xhtml-script.xhtml")
    let scripts = events.compactMap { event -> XMLNodeID? in
      guard case .runScript(let id) = event else { return nil }
      return id
    }
    let closes = events.compactMap { event -> XMLNodeID? in
      guard case .closeElement(let id) = event else { return nil }
      return id
    }
    #expect(scripts == [Self.id(3), Self.id(6)])
    for script in scripts {
      let close = try #require(events.firstIndex(of: .closeElement(script)))
      #expect(events[close + 1] == .runScript(script))
    }
    #expect(closes.count == 7)
  }

  @Test func sendsTheTextBeforeAnErrorThenThrowsIt() throws {
    var builder = try Self.builder("NotWellFormed/text-before-mismatched-end-tag.xml")
    var events: [XMLTreeEvent] = []
    let error = #expect(throws: XMLSyntaxError.self) {
      while let event = try builder.nextEvent() { events.append(event) }
    }
    #expect(error?.code == .mismatchedEndTag)
    #expect(events.last == .insertText("text", into: Self.id(1)))
    #expect(try builder.nextEvent() == nil)
  }
}
