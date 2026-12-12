import Foundation
import StyleOutput
import Testing

/// `contain` and its JSON form.
@Suite struct ContainmentTests {
  @Test func isNoneInitially() {
    #expect(ComputedStyle().contain == .none)
    #expect(ComputedStyle().contain.isNone)
  }

  @Test func strictAndContentAreTheirKeywords() {
    #expect(Containment.strict == Containment(size: true, layout: true, style: true, paint: true))
    #expect(Containment.content == Containment(layout: true, style: true, paint: true))
  }

  @Test(arguments: [
    (#""none""#, Containment.none),
    (#"["paint"]"#, Containment(paint: true)),
    (#"["inline-size", "layout"]"#, Containment(inlineSize: true, layout: true)),
    (#"["size", "layout", "style", "paint"]"#, Containment.strict),
  ])
  func readsAndWritesContainment(json: String, expected: Containment) throws {
    let containment = try JSONDecoder().decode(Containment.self, from: Data(json.utf8))
    #expect(containment == expected)
    let again = try JSONDecoder().decode(
      Containment.self, from: try JSONEncoder().encode(containment))
    #expect(again == expected)
  }

  @Test(arguments: [
    #"[]"#, #"["size", "size"]"#, #"["size", "inline-size"]"#, #"["strict"]"#, #""paint""#,
  ])
  func refusesContainmentThatIsNotOne(json: String) {
    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode(Containment.self, from: Data(json.utf8))
    }
  }
}
