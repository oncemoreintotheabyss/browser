import Foundation
import StyleOutput
import Testing

/// `align-content` and `justify-content`, and their JSON form.
@Suite struct ContentDistributionTests {
  @Test(arguments: [
    (#""space-between""#, ContentDistribution(.spaceBetween)),
    (#""last baseline""#, ContentDistribution(.lastBaseline)),
    (#""flow-start""#, ContentDistribution(.flowStart)),
    (#""safe center""#, ContentDistribution(.center, overflow: .safe)),
    (#""unsafe right""#, ContentDistribution(.right, overflow: .unsafe)),
  ])
  func readsAndWritesKeywords(json: String, expected: ContentDistribution) throws {
    let distribution = try JSONDecoder().decode(ContentDistribution.self, from: Data(json.utf8))
    #expect(distribution == expected)
    #expect(String(decoding: try JSONEncoder().encode(distribution), as: UTF8.self) == json)
  }

  @Test(arguments: ["flex-end", "safe space-around", "unsafe normal", "safe baseline", "safe"])
  func refusesWhatIsNotAComputedValue(text: String) {
    #expect(ContentDistribution(cssText: text) == nil)
  }
}
