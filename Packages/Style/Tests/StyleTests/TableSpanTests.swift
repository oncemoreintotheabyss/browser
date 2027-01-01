import DOM
import Style
import StyleOutput
import Testing

/// How many columns and rows the cells and columns of
/// `Documents/table-properties.html` take. The computed styles are in
/// `Documents/table-properties.styled`.
struct TableSpanTests {
  private typealias Document = (dom: DOMTree, styled: StyledDocument)

  @Test func cellsTakeWhatTheirAttributesSay() throws {
    let document = try Self.document()

    #expect(
      Self.spans(of: "td", in: document) == [
        .single, TableSpan(columns: 2, rows: 1), .single, TableSpan(columns: 1000, rows: 1),
        .single, TableSpan(columns: 1, rows: nil), TableSpan(columns: 1, rows: 65534), .single,
        .single,
      ])
    #expect(Self.spans(of: "th", in: document) == [TableSpan(columns: 2, rows: 3)])
  }

  @Test func columnsDescribeWhatTheirSpanSays() throws {
    let document = try Self.document()

    #expect(Self.spans(of: "colgroup", in: document) == [TableSpan(columns: 2, rows: 1)])
    #expect(Self.spans(of: "col", in: document) == [TableSpan(columns: 3, rows: 1), .single])
  }

  @Test func otherElementsSpanNothing() throws {
    #expect(Self.spans(of: "div", in: try Self.document()) == [.single])
  }

  private static func document() throws -> Document {
    let environment = MediaEnvironment(width: 800, height: 600)
    return try DocumentFixtureTests.style(
      "Documents/table-properties.html", environment: environment)
  }

  private static func spans(of localName: String, in document: Document) -> [TableSpan] {
    document.styled.nodes.filter { document.dom.localName(of: $0) == localName }
      .compactMap(document.styled.styledNode(for:))
      .map(document.styled.tree.tableSpan(of:))
  }
}
