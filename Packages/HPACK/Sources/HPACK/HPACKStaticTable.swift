/// The static table (Appendix A): 61 entries common in HTTP, indexes 1 to 61.
///
/// https://www.rfc-editor.org/rfc/rfc7541#section-2.3.1
enum HPACKStaticTable {
  static let fields: [HPACKHeaderField] = entries.map {
    HPACKHeaderField(name: $0.name, value: $0.value)
  }

  /// The first index whose name and value match, and the first whose name matches.
  static func match(_ field: HPACKHeaderField) -> (full: Int?, name: Int?) {
    var nameIndex: Int?
    for (offset, entry) in fields.enumerated() where entry.name == field.name {
      if entry.value == field.value { return (offset + 1, offset + 1) }
      if nameIndex == nil { nameIndex = offset + 1 }
    }
    return (nil, nameIndex)
  }
}
