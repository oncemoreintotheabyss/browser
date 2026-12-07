import HPACK

/// Reading a field section (RFC 9204 section 4.5): its prefix, the Required Insert Count and
/// the Base, then field lines that refer to the static table, to the dynamic table relative
/// to the Base or after it, or carry literals.
///
/// https://www.rfc-editor.org/rfc/rfc9204#section-4.5
struct QPACKFieldSection {
  var requiredInsertCount: Int
  var base: Int
  /// Where the field lines start.
  var linesStart: Int

  /// The prefix of `block`, with the Required Insert Count decoded against the table as it is
  /// when the section arrives (section 4.5.1.1).
  init(_ block: [UInt8], table: QPACKDynamicTable) throws(QPACKFailure) {
    var index = 0
    let encoded = try QPACKPrimitives.integer(block, at: &index, prefixBits: 8)
    requiredInsertCount = try Self.requiredInsertCount(encoded, table: table)
    guard index < block.count else { throw .truncated }
    let isNegative = block[index] & 0x80 != 0
    let delta = try QPACKPrimitives.integer(block, at: &index, prefixBits: 7)
    if isNegative {
      guard delta < requiredInsertCount else { throw .invalid("a Base below zero") }
      base = requiredInsertCount - delta - 1
    } else {
      base = requiredInsertCount + delta
    }
    linesStart = index
  }

  /// https://www.rfc-editor.org/rfc/rfc9204#section-4.5.1.1
  static func requiredInsertCount(_ encoded: Int, table: QPACKDynamicTable) throws(QPACKFailure)
    -> Int
  {
    guard encoded != 0 else { return 0 }
    let maximumEntries = table.maximumCapacity / 32
    let fullRange = 2 * maximumEntries
    guard encoded <= fullRange else { throw .invalid("a Required Insert Count beyond the range") }
    let maximumValue = table.insertCount + maximumEntries
    let maximumWrapped = (maximumValue / fullRange) * fullRange
    var count = maximumWrapped + encoded - 1
    if count > maximumValue {
      guard count > fullRange else { throw .invalid("a Required Insert Count that does not fit") }
      count -= fullRange
    }
    guard count != 0 else { throw .invalid("a Required Insert Count of zero, encoded as more") }
    return count
  }

  /// The field lines, once the table has every entry they may refer to.
  func fields(_ block: [UInt8], table: QPACKDynamicTable) throws(QPACKFailure) -> [HPACKHeaderField]
  {
    var index = linesStart
    var fields: [HPACKHeaderField] = []
    while index < block.count {
      fields.append(try line(block, at: &index, table: table))
    }
    return fields
  }

  /// https://www.rfc-editor.org/rfc/rfc9204#section-4.5.2
  private func line(_ block: [UInt8], at index: inout Int, table: QPACKDynamicTable)
    throws(QPACKFailure)
    -> HPACKHeaderField
  {
    let octet = block[index]
    switch octet {
    case 0x80...:
      let position = try QPACKPrimitives.integer(block, at: &index, prefixBits: 6)
      return octet & 0x40 != 0
        ? try QPACKStaticTable.field(at: position) : try relative(position, table)
    case 0x40...:
      let position = try QPACKPrimitives.integer(block, at: &index, prefixBits: 4)
      let name =
        octet & 0x10 != 0
        ? try QPACKStaticTable.field(at: position).name : try relative(position, table).name
      return try literal(name, block, &index, isSensitive: octet & 0x20 != 0)
    case 0x20...:
      let name = try QPACKPrimitives.string(block, at: &index, prefixBits: 3)
      return try literal(name, block, &index, isSensitive: octet & 0x10 != 0)
    case 0x10...:
      return try postBase(QPACKPrimitives.integer(block, at: &index, prefixBits: 4), table)
    default:
      let position = try QPACKPrimitives.integer(block, at: &index, prefixBits: 3)
      return try literal(
        postBase(position, table).name, block, &index, isSensitive: octet & 0x08 != 0)
    }
  }

  private func literal(_ name: [UInt8], _ block: [UInt8], _ index: inout Int, isSensitive: Bool)
    throws(QPACKFailure) -> HPACKHeaderField
  {
    let value = try QPACKPrimitives.string(block, at: &index, prefixBits: 7)
    return HPACKHeaderField(name: name, value: value, isSensitive: isSensitive)
  }

  /// A relative index: the entry `position` before the Base.
  private func relative(_ position: Int, _ table: QPACKDynamicTable) throws(QPACKFailure)
    -> HPACKHeaderField
  {
    let absolute = base - 1 - position
    guard absolute >= 0, absolute < requiredInsertCount else {
      throw .invalid("relative index \(position)")
    }
    return try table.field(absolute: absolute)
  }

  /// A post-base index: the entry `position` after the Base.
  private func postBase(_ position: Int, _ table: QPACKDynamicTable) throws(QPACKFailure)
    -> HPACKHeaderField
  {
    let absolute = base + position
    guard absolute < requiredInsertCount else { throw .invalid("post-base index \(position)") }
    return try table.field(absolute: absolute)
  }
}
