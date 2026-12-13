import Foundation

/// The adapter for a JSON data file whose top level is an array of cases, such as
/// web-platform-tests' `url/resources/urltestdata.json`. Strings in the array are comments and
/// are dropped; every other element decodes as one `Entry`.
///
/// Two cases that would get the same ID keep it apart with ` (2)`, ` (3)`, … in suite order,
/// so each is counted once.
public struct JSONDataFile<Entry: Decodable>: SuiteAdapter {
  public var file: URL
  /// Applied to the file's bytes before decoding: for a file JSON decoders reject as it is.
  public var preparing: (Data) -> Data
  /// The case's ID.
  public var id: (Entry) -> String

  public init(
    file: URL, preparing: @escaping (Data) -> Data = { $0 }, id: @escaping (Entry) -> String
  ) {
    self.file = file
    self.preparing = preparing
    self.id = id
  }

  public func cases() throws -> [TestCase<Entry>] {
    let data = preparing(try Data(contentsOf: file))
    let elements = try JSONDecoder().decode([Element].self, from: data)
    var seen: [String: Int] = [:]
    return elements.compactMap { element in
      guard case .entry(let entry) = element else { return nil }
      let base = id(entry)
      seen[base, default: 0] += 1
      let count = seen[base, default: 1]
      return TestCase(id: count == 1 ? base : "\(base) (\(count))", input: entry)
    }
  }

  /// An erratum's `corrected` is the whole case as it should read.
  public func corrected(_ testCase: TestCase<Entry>, by erratum: Erratum) throws -> TestCase<
    Entry
  >? {
    try erratum.corrected(as: Entry.self).map { TestCase(id: testCase.id, input: $0) }
  }

  private enum Element: Decodable {
    case comment
    case entry(Entry)

    init(from decoder: any Decoder) throws {
      if (try? decoder.singleValueContainer().decode(String.self)) != nil {
        self = .comment
      } else {
        self = .entry(try Entry(from: decoder))
      }
    }
  }
}
