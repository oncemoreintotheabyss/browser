import Foundation
import StyleOutput
import Testing

/// `align-items`, `align-self`, `justify-items`, and `justify-self`, and their JSON form.
@Suite struct ItemAlignmentTests {
  @Test(arguments: [
    (#""baseline""#, ItemAlignment(.baseline)),
    (#""last baseline""#, ItemAlignment(.lastBaseline)),
    (#""flow-start""#, ItemAlignment(.flowStart)),
    (#""safe flow-end""#, ItemAlignment(.flowEnd, overflow: .safe)),
    (#""unsafe normal""#, ItemAlignment(.normal, overflow: .unsafe)),
    (#""right""#, ItemAlignment(.right)),
    (#""legacy center""#, try #require(ItemAlignment.legacy(.center))),
  ])
  func readsAndWritesKeywords(json: String, expected: ItemAlignment) throws {
    let alignment = try JSONDecoder().decode(ItemAlignment.self, from: Data(json.utf8))
    #expect(alignment == expected)
    #expect(String(decoding: try JSONEncoder().encode(alignment), as: UTF8.self) == json)
  }

  @Test(arguments: [
    "flex-start", "safe stretch", "unsafe last baseline", "legacy", "legacy start", "safe",
    "center safe",
  ])
  func refusesWhatIsNotAComputedValue(text: String) {
    #expect(ItemAlignment(cssText: text) == nil)
  }

  @Test func legacyTakesOnlyLeftRightAndCenter() {
    #expect(ItemAlignment.legacy(.left)?.cssText == "legacy left")
    #expect(ItemAlignment.legacy(.start) == nil)
  }
}
