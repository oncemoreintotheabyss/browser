import Foundation
import StyleOutput
import Testing

@Suite struct TextIndentTests {
  @Test(arguments: [
    (#"20"#, TextIndent(.length(pixels: 20))),
    (#"{"percent":10}"#, TextIndent(.percentage(percent: 10))),
    (
      #"{"amount":20,"keywords":["hanging","each-line"]}"#,
      TextIndent(.length(pixels: 20), isEachLine: true, isHanging: true)
    ),
  ])
  func readsAndWritesItsForm(json: String, indent: TextIndent) throws {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    #expect(try JSONDecoder().decode(TextIndent.self, from: Data(json.utf8)) == indent)
    #expect(String(decoding: try encoder.encode(indent), as: UTF8.self) == json)
  }

  @Test func refusesAnUnknownKeyword() {
    let json = Data(#"{"amount":20,"keywords":["inside"]}"#.utf8)
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(TextIndent.self, from: json) }
  }
}
