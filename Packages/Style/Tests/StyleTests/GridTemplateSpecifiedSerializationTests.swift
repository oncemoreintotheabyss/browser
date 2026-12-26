import Style
import Testing

/// `grid-template` from its longhands' specified values, as CSSOM's `getPropertyValue()` writes
/// it.
struct GridTemplateSpecifiedSerializationTests {
  private func shorthand(rows: String, columns: String, areas: String) -> String? {
    SpecifiedValueSerialization.shorthandValue(
      of: "grid-template",
      longhands: [
        "grid-template-rows": rows, "grid-template-columns": columns,
        "grid-template-areas": areas,
      ])
  }

  @Test func withoutAreasItIsRowsSlashColumns() {
    #expect(shorthand(rows: "none", columns: "none", areas: "none") == "none")
    #expect(shorthand(rows: "[a] 10px", columns: "none", areas: "none") == "[a] 10px / none")
    #expect(
      shorthand(rows: "none", columns: "repeat(2, 1fr)", areas: "none") == "none / repeat(2, 1fr)")
  }

  @Test func areasAreWrittenBesideTheirRows() {
    #expect(
      shorthand(rows: "[a] 10px [b c] auto [d]", columns: "none", areas: "\"a\" \"b\"")
        == "[a] \"a\" 10px [b c] \"b\" [d]")
    #expect(
      shorthand(rows: "auto", columns: "1fr [x] 2fr", areas: "\"a a\"") == "\"a a\" / 1fr [x] 2fr")
  }

  @Test func areasThatCannotBeWrittenBesideTheRowsAreEmpty() {
    #expect(shorthand(rows: "none", columns: "1px", areas: "\"a\"") == "")
    #expect(shorthand(rows: "10px 20px", columns: "none", areas: "\"a\"") == "")
    #expect(shorthand(rows: "repeat(1, 10px)", columns: "none", areas: "\"a\"") == "")
    #expect(shorthand(rows: "10px", columns: "repeat(2, 1fr)", areas: "\"a\"") == "")
  }
}
