/// The header of a gzip member (RFC 1952 section 2.3), which comes before its DEFLATE data.
///
/// https://www.rfc-editor.org/rfc/rfc1952#section-2.3
enum GzipHeader {
  private static let textFlag: UInt8 = 0x01
  private static let headerCRCFlag: UInt8 = 0x02
  private static let extraFlag: UInt8 = 0x04
  private static let nameFlag: UInt8 = 0x08
  private static let commentFlag: UInt8 = 0x10

  /// The header's length in bytes, or `nil` when `bytes` end before it does.
  ///
  /// - Throws: when the bytes are not a gzip header with the DEFLATE method.
  static func length(of bytes: [UInt8]) throws(ContentDecodingFailure) -> Int? {
    // ID1 ID2 CM FLG MTIME(4) XFL OS.
    guard bytes.count >= 10 else {
      if !bytes.isEmpty, bytes[0] != 0x1F { throw ContentDecodingFailure("not gzip data") }
      return nil
    }
    guard bytes[0] == 0x1F, bytes[1] == 0x8B, bytes[2] == 8 else {
      throw ContentDecodingFailure("not gzip data")
    }
    let flags = bytes[3]
    var position = 10
    if flags & extraFlag != 0 {
      guard bytes.count >= position + 2 else { return nil }
      position += 2 + Int(bytes[position]) + Int(bytes[position + 1]) << 8
    }
    for flag in [nameFlag, commentFlag] where flags & flag != 0 {
      // A zero-terminated string.
      guard position <= bytes.count, let end = bytes[position...].firstIndex(of: 0) else {
        return nil
      }
      position = end + 1
    }
    if flags & headerCRCFlag != 0 { position += 2 }
    return bytes.count >= position ? position : nil
  }
}
