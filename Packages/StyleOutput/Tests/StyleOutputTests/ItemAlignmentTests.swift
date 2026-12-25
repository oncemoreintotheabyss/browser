import Foundation
import StyleOutput
import Testing

/// `align-items`, `align-self`, `justify-items`, and `justify-self`, and their JSON form.
@Suite struct ItemAlignmentTests {
  @Test(arguments: [
    (#""baseline""#, ItemAlignment.baseline),
    (#""last baseline""#, ItemAlignment.lastBaseline),
  ])
  func readsAndWritesBaselines(json: String, expected: ItemAlignment) throws {
    let alignment = try JSONDecoder().decode(ItemAlignment.self, from: Data(json.utf8))
    #expect(alignment == expected)
    #expect(String(decoding: try JSONEncoder().encode(alignment), as: UTF8.self) == json)
  }
}
