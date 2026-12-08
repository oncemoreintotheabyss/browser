/// Decodes header blocks, keeping the dynamic table the encoder at the other end keeps. One
/// per connection direction: blocks must be decoded in the order they were sent.
///
/// https://www.rfc-editor.org/rfc/rfc7541#section-3
public struct HPACKDecoder: Sendable {
  /// The largest dynamic table the encoder may ask for: HTTP/2's SETTINGS_HEADER_TABLE_SIZE
  /// that this end sent.
  public var maximumTableSizeLimit: Int
  /// The largest decoded header list accepted, by HTTP/2's measure (the sum of each field's
  /// table size): SETTINGS_MAX_HEADER_LIST_SIZE.
  public var maximumHeaderListSize: Int

  private var table: HPACKDynamicTable

  public init(maximumTableSize: Int = 4096, maximumHeaderListSize: Int = 256 * 1024) {
    maximumTableSizeLimit = maximumTableSize
    self.maximumHeaderListSize = maximumHeaderListSize
    table = HPACKDynamicTable(maximumSize: maximumTableSize)
  }

  /// The dynamic table's current size, by HPACK's measure.
  public var tableSize: Int { table.size }

  /// Decodes one complete header block (a HEADERS frame's fragment and its CONTINUATIONs).
  public mutating func decode(_ block: [UInt8]) throws(HPACKError) -> [HPACKHeaderField] {
    var fields: [HPACKHeaderField] = []
    var listSize = 0
    var index = 0
    while index < block.count {
      let octet = block[index]
      if octet & 0xE0 == 0x20 {
        guard fields.isEmpty else { throw .tableSizeUpdateNotAtStart }
        let size = try HPACKInteger.decode(block, at: &index, prefixBits: 5)
        guard size <= maximumTableSizeLimit else { throw .tableSizeUpdateTooLarge(size) }
        table.resize(to: size)
        continue
      }
      let field = try decodeField(block, at: &index)
      listSize += field.tableSize
      guard listSize <= maximumHeaderListSize else { throw .headerListTooLarge }
      fields.append(field)
    }
    return fields
  }

  /// One field representation (section 6): indexed, or a literal with incremental indexing,
  /// without indexing, or never indexed.
  private mutating func decodeField(_ block: [UInt8], at index: inout Int) throws(HPACKError)
    -> HPACKHeaderField
  {
    let octet = block[index]
    if octet & 0x80 != 0 {
      return try field(at: HPACKInteger.decode(block, at: &index, prefixBits: 7))
    }
    let isIndexed = octet & 0xC0 == 0x40
    let isSensitive = octet & 0xF0 == 0x10
    let nameIndex = try HPACKInteger.decode(block, at: &index, prefixBits: isIndexed ? 6 : 4)
    let name =
      nameIndex == 0 ? try HPACKString.decode(block, at: &index) : try field(at: nameIndex).name
    let value = try HPACKString.decode(block, at: &index)
    let field = HPACKHeaderField(name: name, value: value, isSensitive: isSensitive)
    if isIndexed { table.add(field) }
    return field
  }

  /// The entry at an index of the static table, then the dynamic table (section 2.3.3).
  private func field(at index: Int) throws(HPACKError) -> HPACKHeaderField {
    if index >= 1, index <= HPACKStaticTable.fields.count {
      return HPACKStaticTable.fields[index - 1]
    }
    guard let field = table[index - HPACKStaticTable.fields.count - 1] else {
      throw .invalidIndex(index)
    }
    return field
  }
}
