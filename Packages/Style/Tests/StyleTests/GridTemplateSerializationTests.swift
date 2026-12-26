import Style
import StyleOutput
import Testing

/// `grid-template-columns`, `grid-template-rows`, and `grid-template-areas` as
/// `getComputedStyle()` writes them.
struct GridTemplateSerializationTests {
  private let list = GridTrackList(components: [
    .size(.breadth(.length(.length(pixels: 1)))),
    .lineNames(["a"]),
    .repetition(
      GridTrackRepetition(
        count: .times(2),
        components: [.lineNames(["b"]), .size(.breadth(.flex(1))), .lineNames(["c"])])),
    .lineNames(["d"]),
  ])

  @Test func aTrackListIsWrittenAsSpecifiedOutsideAGrid() {
    var style = ComputedStyle()
    style.gridTemplateColumns = list

    #expect(
      ComputedValueSerialization.resolvedValue(of: .gridTemplateColumns, in: style)
        == "1px [a] repeat(2, [b] 1fr [c]) [d]")
  }

  @Test func aGridContainerWritesItsRepetitionsOut() {
    var style = ComputedStyle()
    style.display = .box(outside: .block, inside: .grid, isListItem: false)
    style.gridTemplateColumns = list

    #expect(
      ComputedValueSerialization.resolvedValue(of: .gridTemplateColumns, in: style)
        == "1px [a b] 1fr [c b] 1fr [c d]")
  }

  @Test func anAutoRepetitionIsKeptOnAGridContainer() {
    var style = ComputedStyle()
    style.display = .box(outside: .block, inside: .grid, isListItem: false)
    style.gridTemplateRows = GridTrackList(components: [
      .repetition(
        GridTrackRepetition(
          count: .autoFill, components: [.size(.breadth(.length(.length(pixels: 5))))]))
    ])

    #expect(
      ComputedValueSerialization.resolvedValue(of: .gridTemplateRows, in: style)
        == "repeat(auto-fill, 5px)")
  }

  @Test func areasAreAStringPerRow() {
    var style = ComputedStyle()
    style.gridTemplateAreas = GridTemplateAreas(rows: [["a", "a"], ["b", nil]])

    #expect(
      ComputedValueSerialization.resolvedValue(of: .gridTemplateAreas, in: style)
        == "\"a a\" \"b .\"")
    #expect(
      ComputedValueSerialization.resolvedValue(of: .gridTemplateAreas, in: ComputedStyle())
        == "none")
  }
}
