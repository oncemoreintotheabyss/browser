import Foundation
import StyleOutput
import Testing

/// `aspect-ratio`: CSS Sizing 4, section 4.1.
@Suite struct AspectRatioTests {
  @Test func initialValueIsAuto() {
    #expect(ComputedStyle().aspectRatio == .auto)
  }

  @Test func aRatioWinsOverTheNaturalOneUnlessItSaysAuto() {
    #expect(AspectRatio.auto.preferredRatio(natural: nil) == nil)
    #expect(AspectRatio.auto.preferredRatio(natural: 3) == 3)
    #expect(AspectRatio.ratio(width: 4, height: 2).preferredRatio(natural: 3) == 2)
    #expect(AspectRatio.autoOr(width: 4, height: 2).preferredRatio(natural: 3) == 3)
    #expect(AspectRatio.autoOr(width: 4, height: 2).preferredRatio(natural: nil) == 2)
  }

  @Test(arguments: [(0.0, 9.0), (16, 0), (0, 0), (.infinity, 1)])
  func aDegenerateRatioBehavesAsAuto(width: Double, height: Double) {
    let ratio = AspectRatio.ratio(width: width, height: height)
    #expect(ratio.preferredRatio(natural: nil) == nil)
    #expect(ratio.preferredRatio(natural: 3) == 3)
  }

  @Test(arguments: [
    (AspectRatio.auto, #""auto""#), (.ratio(width: 16, height: 9), "[16,9]"),
    (.autoOr(width: 16, height: 9), #"{"auto":[16,9]}"#),
  ])
  func readsAndWritesItsJSON(ratio: AspectRatio, json: String) throws {
    #expect(try JSONDecoder().decode(AspectRatio.self, from: Data(json.utf8)) == ratio)
    #expect(String(decoding: try JSONEncoder().encode(ratio), as: UTF8.self) == json)
  }
}
