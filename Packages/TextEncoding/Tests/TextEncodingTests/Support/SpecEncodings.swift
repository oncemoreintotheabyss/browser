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

  let entries: [Entry]

  init() throws {
    let url = Fixtures.root.appending(path: "Spec/encodings.json")
    let sections = try JSONDecoder().decode([Section].self, from: Data(contentsOf: url))
    entries = sections.flatMap(\.encodings)
  }
}
