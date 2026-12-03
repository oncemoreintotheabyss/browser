import Foundation

/// The standard's `encodings.json`: every encoding name and its labels.
struct SpecEncodings {
  struct Section: Decodable {
    let encodings: [Entry]
    let heading: String
  }

  struct Entry: Decodable {
    let labels: [String]
    let name: String
  }

  let sections: [Section]

  var entries: [Entry] { sections.flatMap(\.encodings) }

  /// The names under "Legacy single-byte encodings".
  var singleByteNames: [String] {
    sections
      .filter { $0.heading == "Legacy single-byte encodings" }
      .flatMap(\.encodings)
      .map(\.name)
  }

  init() throws {
    let url = Fixtures.root.appending(path: "Spec/encodings.json")
    sections = try JSONDecoder().decode([Section].self, from: Data(contentsOf: url))
  }
}
