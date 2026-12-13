/// A `urltestdata.json` case decoded by ConformanceRunner's `JSONDataFile`: every field whose
/// value is a string is an expected attribute, as `URLTestCase(fields:)` reads them.
extension URLTestCase: Decodable {
  init(from decoder: any Decoder) throws {
    let fields = try decoder.singleValueContainer().decode([String: Field].self)
    var values: [String: Any] = fields.compactMapValues(\.string)
    values["failure"] = fields["failure"]?.bool
    guard let testCase = URLTestCase(fields: values) else {
      throw DecodingError.dataCorrupted(
        .init(codingPath: decoder.codingPath, debugDescription: "A case without an input"))
    }
    self = testCase
  }

  /// A field's value, when it is a string or a Boolean; nil (as for `base`) otherwise.
  private struct Field: Decodable {
    var string: String?
    var bool: Bool?

    init(from decoder: any Decoder) throws {
      let container = try decoder.singleValueContainer()
      string = try? container.decode(String.self)
      bool = try? container.decode(Bool.self)
    }
  }
}
