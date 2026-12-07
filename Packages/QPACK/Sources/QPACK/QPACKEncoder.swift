import HPACK

/// Encodes field sections with the static table and literals only, never the dynamic table,
/// so nothing it sends can block the peer's decoder and it needs no encoder stream (RFC 9204
/// section 2.1). A sensitive field is a literal that intermediaries must not index either.
///
/// https://www.rfc-editor.org/rfc/rfc9204#section-4.5
public struct QPACKEncoder: Sendable {
  public init() {}

  public func encode(_ fields: [HPACKHeaderField]) -> [UInt8] {
    // Required Insert Count 0 and Delta Base 0: no dynamic table.
    var output: [UInt8] = [0x00, 0x00]
    for field in fields {
      let (full, name) = QPACKStaticTable.match(field)
      if let full, !field.isSensitive {
        HPACKInteger.encode(full, prefixBits: 6, flags: 0xC0, into: &output)
        continue
      }
      let neverIndexed: UInt8 = field.isSensitive ? 0x20 : 0
      if let name {
        HPACKInteger.encode(name, prefixBits: 4, flags: 0x50 | neverIndexed, into: &output)
      } else {
        QPACKPrimitives.appendString(
          field.name, prefixBits: 3, flags: 0x20 | neverIndexed >> 1, to: &output)
      }
      QPACKPrimitives.appendString(field.value, prefixBits: 7, flags: 0, to: &output)
    }
    return output
  }
}
