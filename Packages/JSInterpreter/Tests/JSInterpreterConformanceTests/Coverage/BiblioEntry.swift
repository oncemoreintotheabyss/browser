/// One entry of an ecmarkup biblio: the parts of a clause or a built-in function entry that
/// `ECMAScriptBiblio` reads. Other kinds of entry decode with these empty.
struct BiblioEntry: Decodable {
  var type: String
  var id: String?
  var title: String?
  /// A clause's section number, such as `23.1.3.21`. A table's or a figure's is an integer,
  /// which is not read.
  var number: String?
  /// A built-in function's name.
  var name: String?
  /// The ID of a built-in function's clause.
  var clause: String?

  private enum CodingKeys: String, CodingKey {
    case clause
    case id
    case name
    case number
    case title
    case type
  }

  init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    type = try container.decode(String.self, forKey: .type)
    id = try? container.decode(String.self, forKey: .id)
    title = try? container.decode(String.self, forKey: .title)
    number = try? container.decode(String.self, forKey: .number)
    name = try? container.decode(String.self, forKey: .name)
    clause = try? container.decode(String.self, forKey: .clause)
  }
}
