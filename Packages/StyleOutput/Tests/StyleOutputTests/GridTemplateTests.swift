import Foundation
import StyleOutput
import Testing

/// Track lists with line names and repetitions, and template areas, as `grid-templates.json`
/// gives them.
@Suite struct GridTemplateTests {
  private func styles() throws -> [ComputedStyle] {
    let tree = try Fixture.gridTemplates.styledTree()
    let root = try #require(tree.root)
    return [tree.style(of: root)] + tree.children(of: root).map { tree.style(of: $0) }
  }

  @Test func aTrackListKeepsItsLineNamesAndRepetitions() throws {
    let style = try styles()[0]

    #expect(
      style.gridTemplateColumns.components == [
        .lineNames(["full-start", "side-start"]),
        .size(.breadth(.length(.length(pixels: 200)))),
        .lineNames(["side-end"]),
        .repetition(
          GridTrackRepetition(
            count: .times(2), components: [.size(.breadth(.flex(1))), .lineNames(["gutter"])])),
        .lineNames(["full-end"]),
      ])
  }

  @Test func anAutoRepetitionIsKeptUnexpanded() throws {
    let styles = try styles()

    #expect(styles[0].gridTemplateRows.autoRepetition?.count == .autoFill)
    #expect(styles[1].gridTemplateColumns.autoRepetition?.count == .autoFit)
    #expect(styles[0].gridTemplateColumns.autoRepetition == nil)
  }

  @Test func sizesExpandEachRepetition() throws {
    let rows = try styles()[0].gridTemplateRows

    let row = GridTrackSize.minmax(minimum: .length(.length(pixels: 100)), maximum: .flex(1))
    #expect(
      rows.sizes(autoRepetitions: 2) == [
        .breadth(.length(.length(pixels: 50))), row, row, .breadth(.length(.length(pixels: 20))),
      ])
  }

  @Test func lineNamesMergeWhereRepetitionsMeet() throws {
    let columns = try styles()[0].gridTemplateColumns

    #expect(
      columns.lineNames(autoRepetitions: 0) == [
        ["full-start", "side-start"], ["side-end"], ["gutter"], ["gutter", "full-end"],
      ])
  }

  @Test func lineNamesInsideAnAutoRepetitionRepeat() throws {
    let rows = try styles()[0].gridTemplateRows

    #expect(rows.lineNames(autoRepetitions: 2) == [[], ["row"], ["row"], ["last"], []])
  }

  @Test func aPlainArrayIsAListOfSizes() throws {
    let style = try Fixture.namedGridLines.styledTree()
    let root = try #require(style.root)

    #expect(style.style(of: root).gridTemplateRows.sizes(autoRepetitions: 0).count == 2)
  }

  @Test func templateAreasKeepTheirRows() throws {
    let areas = try styles()[0].gridTemplateAreas

    #expect(areas.rows == [["head", "head"], ["side", "main"], ["side", nil]])
    #expect(try styles()[1].gridTemplateAreas == .none)
  }

  @Test func namedAreasSpanTheirCells() throws {
    let areas = try styles()[0].gridTemplateAreas.namedAreas

    #expect(areas["head"] == GridNamedArea(rows: 0..<1, columns: 0..<2))
    #expect(areas["side"] == GridNamedArea(rows: 1..<3, columns: 0..<1))
    #expect(areas["main"] == GridNamedArea(rows: 1..<2, columns: 1..<2))
    #expect(areas.count == 3)
  }

  @Test func encodingReadsBack() throws {
    let style = try styles()[0]
    var copy = ComputedStyle()
    copy.gridTemplateColumns = style.gridTemplateColumns
    copy.gridTemplateRows = style.gridTemplateRows
    copy.gridTemplateAreas = style.gridTemplateAreas

    let data = try JSONEncoder().encode(copy)

    #expect(try JSONDecoder().decode(ComputedStyle.self, from: data) == copy)
  }
}
