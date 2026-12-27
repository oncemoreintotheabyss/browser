/// What follows an extended attribute's `=` in webref's parsed IDL: one identifier, a list, or
/// `*`, read as the identifiers it names.
struct IDLExtendedAttributeValue: Decodable {
  private struct Item: Decodable {
    var value: String
  }

  var identifiers: [String]

  private enum CodingKeys: String, CodingKey {
    case type
    case value
  }

  init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    if try container.decode(String.self, forKey: .type) == "*" {
      identifiers = ["*"]
    } else if let identifier = try? container.decode(String.self, forKey: .value) {
      identifiers = [identifier]
    } else {
      identifiers = (try? container.decode([Item].self, forKey: .value).map(\.value)) ?? []
    }
  }
}
