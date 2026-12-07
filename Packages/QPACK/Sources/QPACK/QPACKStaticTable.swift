import HPACK

/// The static table (Appendix A): 99 entries, indexes 0 to 98.
///
/// https://www.rfc-editor.org/rfc/rfc9204#section-3.1
enum QPACKStaticTable {
  static let fields: [HPACKHeaderField] = entries.map {
    HPACKHeaderField(name: $0.name, value: $0.value)
  }

  /// The first index whose name and value match, and the first whose name matches.
  static func match(_ field: HPACKHeaderField) -> (full: Int?, name: Int?) {
    var nameIndex: Int?
    for (index, entry) in fields.enumerated() where entry.name == field.name {
      if entry.value == field.value { return (index, index) }
      if nameIndex == nil { nameIndex = index }
    }
    return (nil, nameIndex)
  }

  static func field(at index: Int) throws(QPACKFailure) -> HPACKHeaderField {
    guard fields.indices.contains(index) else { throw .invalid("static index \(index)") }
    return fields[index]
  }
}
