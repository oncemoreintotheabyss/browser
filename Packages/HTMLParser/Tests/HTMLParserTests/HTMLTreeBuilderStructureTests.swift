import HTMLParser
import Testing

/// The events for tables, templates, and framesets: the places where a node goes somewhere
/// other than the end of the current node.
@Suite struct HTMLTreeBuilderStructureTests {
  static func events(from markup: String) -> [HTMLTreeEvent] {
    HTMLTreeBuilderTests.events(from: HTMLTreeBuilder(markup))
  }

  static func node(_ rawValue: Int) -> HTMLNodeID {
    HTMLNodeID(rawValue: rawValue)
  }

  @Test func fosterParentsTextBeforeTheTable() {
    let events = Self.events(from: "<table>x")

    // html 1, head 2, body 3, table 4.
    let beforeTable = HTMLInsertionPoint(parent: Self.node(3), before: Self.node(4))
    #expect(events.contains(.insertText("x", into: beforeTable)))
  }

  @Test func fosterParentsAnElementBeforeTheTable() {
    let events = Self.events(from: "<table><b>")

    let beforeTable = HTMLInsertionPoint(parent: Self.node(3), before: Self.node(4))
    #expect(events.contains(.insert(Self.node(5), into: beforeTable)))
  }

  @Test func keepsWhitespaceInsideTheTable() {
    let events = Self.events(from: "<table> <tr>")

    #expect(events.contains(.insertText(" ", into: HTMLInsertionPoint(parent: Self.node(4)))))
  }

  @Test func insertsIntoTheTemplateContents() {
    let events = Self.events(from: "<template>a<p>")

    // html 1, head 2, template 3, its contents 4, p 5.
    let contents = HTMLInsertionPoint(parent: Self.node(4))
    #expect(events.contains(.createTemplateContents(Self.node(4), template: Self.node(3))))
    #expect(events.contains(.insert(Self.node(3), into: HTMLInsertionPoint(parent: Self.node(2)))))
    #expect(events.contains(.insertText("a", into: contents)))
    #expect(events.contains(.insert(Self.node(5), into: contents)))
  }

  @Test func doesNotNameTheFormInsideATemplate() {
    let events = Self.events(from: "<form><template><input>")

    let input = events.compactMap { event -> HTMLElementDescription? in
      if case .createElement(_, let description) = event, description.localName == "input" {
        return description
      }
      return nil
    }
    #expect(input.first?.formOwner == nil)
    #expect(input.count == 1)
  }

  @Test func removesTheBodyAFramesetReplaces() {
    let events = Self.events(from: "<p><frameset>")

    // html 1, head 2, an implied body 3, p 4, frameset 5.
    let replaced: [HTMLTreeEvent] = [
      .remove(Self.node(3)),
      .closeElement(Self.node(4)),
      .closeElement(Self.node(3)),
    ]
    let start = events.firstIndex(of: .remove(Self.node(3))) ?? 0
    #expect(Array(events[start...].prefix(3)) == replaced)
    #expect(events.contains(.insert(Self.node(5), into: HTMLInsertionPoint(parent: Self.node(1)))))
  }
}
