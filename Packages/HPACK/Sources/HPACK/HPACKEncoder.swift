/// Encodes header blocks, keeping the dynamic table the decoder at the other end keeps. One
/// per connection direction.
///
/// Each field is sent as an index when a table holds it whole; otherwise as a literal added to
/// the dynamic table, with its name as an index when a table holds the name. A sensitive field
/// is a literal never indexed. Strings are Huffman-coded unless that is longer.
///
/// https://www.rfc-editor.org/rfc/rfc7541#section-6
public struct HPACKEncoder: Sendable {
  private var table: HPACKDynamicTable
  /// A size change not yet signalled to the decoder: the smallest size since the last block,
  /// then the current one (section 4.2).
  private var pendingSizeUpdates: [Int] = []

  public init(maximumTableSize: Int = 4096) {
    table = HPACKDynamicTable(maximumSize: maximumTableSize)
  }

  /// The dynamic table's maximum size.
  public var maximumTableSize: Int { table.maximumSize }

  /// Changes the table's maximum size, at most the decoder's SETTINGS_HEADER_TABLE_SIZE. The
  /// next block starts by saying so.
  public mutating func setMaximumTableSize(_ size: Int) {
    let smallest = min(pendingSizeUpdates.first ?? table.maximumSize, size)
    pendingSizeUpdates = smallest == size ? [size] : [smallest, size]
    table.resize(to: size)
  }

  /// Encodes one header block.
  public mutating func encode(_ fields: [HPACKHeaderField]) -> [UInt8] {
    var output: [UInt8] = []
    for size in pendingSizeUpdates {
      HPACKInteger.encode(size, prefixBits: 5, flags: 0x20, into: &output)
    }
    pendingSizeUpdates = []
    for field in fields { encode(field, into: &output) }
    return output
  }

  private mutating func encode(_ field: HPACKHeaderField, into output: inout [UInt8]) {
    let (full, name) = match(field)
    if let full, !field.isSensitive {
      HPACKInteger.encode(full, prefixBits: 7, flags: 0x80, into: &output)
      return
    }
    if field.isSensitive {
      HPACKInteger.encode(name ?? 0, prefixBits: 4, flags: 0x10, into: &output)
    } else {
      HPACKInteger.encode(name ?? 0, prefixBits: 6, flags: 0x40, into: &output)
    }
    if name == nil { HPACKString.encode(field.name, into: &output) }
    HPACKString.encode(field.value, into: &output)
    if !field.isSensitive { table.add(field) }
  }

  /// The index of a whole match and of a name match, in the static table first.
  private func match(_ field: HPACKHeaderField) -> (full: Int?, name: Int?) {
    let fromStatic = HPACKStaticTable.match(field)
    let fromDynamic = table.match(field)
    let offset = HPACKStaticTable.fields.count + 1
    return (
      fromStatic.full ?? fromDynamic.full.map { $0 + offset },
      fromStatic.name ?? fromDynamic.name.map { $0 + offset }
    )
  }
}
