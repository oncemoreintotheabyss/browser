import DisplayList
import Foundation
import Testing

/// The system UI font's JSON form.
@Suite struct FontSourceTests {
  @Test func systemUIFontReadsAndWrites() throws {
    let json = #"{ "source": { "systemUI": { "isItalic": true } }, "size": 13, "variations": [] }"#
    let font = try JSONDecoder().decode(Font.self, from: Data(json.utf8))

    #expect(font.source == .systemUI(isItalic: true))
    #expect(try JSONDecoder().decode(Font.self, from: JSONEncoder().encode(font)) == font)
  }
}
