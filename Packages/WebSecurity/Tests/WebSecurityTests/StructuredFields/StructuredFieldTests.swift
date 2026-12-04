import Foundation
import Testing

@testable import WebSecurity

@Suite struct StructuredFieldTests {
  @Test func parsesADictionaryWithInnerListsAndParameters() throws {
    let dictionary = try #require(
      StructuredField.Dictionary(
        parsing: #"camera=(self "https://a.example"), fullscreen=*;report-to=x"#)
    )
    #expect(dictionary.members.map(\.key) == ["camera", "fullscreen"])
    let camera = StructuredField.InnerList([
      StructuredField.Item(.token("self")), StructuredField.Item(.string("https://a.example")),
    ])
    #expect(dictionary["camera"] == .innerList(camera))
    let fullscreen = StructuredField.Item(
      .token("*"),
      parameters: StructuredField.Parameters([
        StructuredField.Parameter(key: "report-to", value: .token("x"))
      ])
    )
    #expect(dictionary["fullscreen"] == .item(fullscreen))
  }

  @Test func aDuplicateKeyOverwritesInPlace() throws {
    let dictionary = try #require(StructuredField.Dictionary(parsing: "a=1, b=2, a=3"))
    #expect(dictionary.serialized == "a=3, b=2")
  }

  @Test func refusesNonASCIIAndTrailingCommas() {
    #expect(StructuredField.List(parsing: "a, b,") == nil)
    #expect(StructuredField.Item(parsing: "\"caf\u{E9}\"") == nil)
  }

  @Test func decimalsKeepTheirDigitsAndRoundTiesToEven() throws {
    let item = try #require(StructuredField.Item(parsing: "-1.230"))
    #expect(item.value == .decimal(Decimal(string: "-1.23")!))
    #expect(StructuredField.Item(.decimal(Decimal(string: "0.5015")!)).serialized == "0.502")
    #expect(StructuredField.Item(.decimal(Decimal(string: "2")!)).serialized == "2.0")
  }

  @Test func byteSequencesAcceptMissingPadding() throws {
    let item = try #require(StructuredField.Item(parsing: ":aGVsbG8:"))
    #expect(item.value == .byteSequence(Array("hello".utf8)))
    #expect(item.serialized == ":aGVsbG8=:")
  }
}
