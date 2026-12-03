import Foundation

/// The encodings table web-platform-tests ships as `encoding/resources/encodings.js`:
/// a JavaScript file holding one JSON array.
struct WPTEncodingsTable {
  let sections: [SpecEncodings.Section]

  var entries: [SpecEncodings.Entry] { sections.flatMap(\.encodings) }

  /// The encodings under "Legacy single-byte encodings".
  var singleByteEntries: [SpecEncodings.Entry] {
    sections
      .filter { $0.heading == "Legacy single-byte encodings" }
      .flatMap(\.encodings)
  }

  init() throws {
    let url = Fixtures.wptEncoding.appending(path: "resources/encodings.js")
    let script = try String(contentsOf: url, encoding: .utf8)
    guard let start = script.firstIndex(of: "["), let end = script.lastIndex(of: "]") else {
      throw CocoaError(.fileReadCorruptFile)
    }
    let json = Data(script[start...end].utf8)
    sections = try JSONDecoder().decode([SpecEncodings.Section].self, from: json)
  }
}
