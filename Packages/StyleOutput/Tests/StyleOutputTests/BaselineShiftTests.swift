import Foundation
import StyleOutput
import Testing

/// `baseline-shift` and its JSON form.
@Suite struct BaselineShiftTests {
  @Test(arguments: [
    (#""sub""#, BaselineShift.sub),
    (#""top""#, BaselineShift.top),
    ("-10", BaselineShift.length(.length(pixels: -10))),
    (#"{"percent":20}"#, BaselineShift.length(.percentage(percent: 20))),
  ])
  func readsAndWritesShifts(json: String, expected: BaselineShift) throws {
    let shift = try JSONDecoder().decode(BaselineShift.self, from: Data(json.utf8))
    #expect(shift == expected)
    #expect(String(decoding: try JSONEncoder().encode(shift), as: UTF8.self) == json)
  }

  @Test func refusesOtherKeywords() {
    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode(BaselineShift.self, from: Data(#""middle""#.utf8))
    }
  }

  @Test func initialValueIsZero() {
    #expect(ComputedStyle.initial.baselineShift == .length(.length(pixels: 0)))
  }
}
