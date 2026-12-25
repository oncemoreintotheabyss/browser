import Foundation
import StyleOutput
import Testing

/// `white-space-trim` and `text-wrap-style`, as `every-property.json` gives them, their
/// initial values, and the JSON form of `white-space-trim`.
@Suite struct WhiteSpaceTrimTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.whiteSpaceTrim == WhiteSpaceTrim(discardBefore: true, discardInner: true))
    #expect(style.textWrapStyle == .balance)
  }

  @Test func initialValuesAreNoneAndAuto() {
    #expect(ComputedStyle().whiteSpaceTrim == WhiteSpaceTrim.none)
    #expect(ComputedStyle().textWrapStyle == .auto)
  }

  @Test(arguments: [
    (#""none""#, WhiteSpaceTrim.none),
    (#"["discard-after"]"#, WhiteSpaceTrim(discardAfter: true)),
    (
      #"["discard-before","discard-after","discard-inner"]"#,
      WhiteSpaceTrim(discardBefore: true, discardAfter: true, discardInner: true)
    ),
  ])
  func readsAndWritesWhiteSpaceTrim(json: String, expected: WhiteSpaceTrim) throws {
    let trim = try JSONDecoder().decode(WhiteSpaceTrim.self, from: Data(json.utf8))
    #expect(trim == expected)
    #expect(String(decoding: try JSONEncoder().encode(trim), as: UTF8.self) == json)
  }

  @Test(arguments: [#"[]"#, #"["discard-after","discard-after"]"#, #""discard-inner""#])
  func refusesOtherForms(json: String) {
    #expect(throws: (any Error).self) {
      try JSONDecoder().decode(WhiteSpaceTrim.self, from: Data(json.utf8))
    }
  }
}
