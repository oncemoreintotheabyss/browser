import Foundation

/// The encodings table web-platform-tests ships as `encoding/resources/encodings.js`:
/// a JavaScript file holding one JSON array.
struct WPTEncodingsTable {
  let entries: [SpecEncodings.Entry]

  init() throws {
    let url = Fixtures.wptEncoding.appending(path: "resources/encodings.js")
    let script = try String(contentsOf: url, encoding: .utf8)
    guard let start = script.firstIndex(of: "["), let end = script.lastIndex(of: "]") else {
      throw CocoaError(.fileReadCorruptFile)
    }
    let json = Data(script[start...end].utf8)
    let sections = try JSONDecoder().decode([SpecEncodings.Section].self, from: json)
    entries = sections.flatMap(\.encodings)
  }
}
