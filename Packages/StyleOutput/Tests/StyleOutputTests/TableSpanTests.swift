import Foundation
import StyleOutput
import Testing

/// How many columns and rows a cell takes, and `table.json`, which has each
/// kind of span.
@Suite struct TableSpanTests {
  @Test func aNodeSpansOneOfEachUntilSaidOtherwise() {
    var tree = StyledTree()
    let root = tree.setRoot(style: ComputedStyle(), origin: .init(node: 1))
    #expect(tree.tableSpan(of: root) == .single)

    tree.setTableSpan(TableSpan(columns: 3, rows: 2), of: root)
    #expect(tree.tableSpan(of: root) == TableSpan(columns: 3, rows: 2))

    tree.setTableSpan(nil, of: root)
    #expect(tree.tableSpan(of: root) == .single)
  }

  @Test func sayingOneOfEachIsSayingNothing() {
    var plain = StyledTree()
    let root = plain.setRoot(style: ComputedStyle(), origin: .init(node: 1))
    var said = plain
    said.setTableSpan(.single, of: root)

    #expect(said == plain)
  }

  @Test func readsTheTableFixture() throws {
    let tree = try Fixture.table.styledTree()
    let spans = (0..<tree.count).map(StyledNodeID.init(index:))
      .filter { tree.kind(of: $0) == .element }
      .map(tree.tableSpan(of:))

    #expect(
      spans == [
        .single, TableSpan(columns: 2, rows: 1), .single, .single,
        TableSpan(columns: 2, rows: 1), TableSpan(columns: 1, rows: nil), .single,
      ])
  }

  @Test func writesNoOnes() throws {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let json = try [TableSpan(columns: 2, rows: 1), TableSpan(columns: 1, rows: nil)].map {
      String(decoding: try encoder.encode($0), as: UTF8.self)
    }

    #expect(json == [#"{"columns":2}"#, #"{"rows":0}"#])
  }
}
