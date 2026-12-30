import CoreText
import Foundation

/// The bytes of one OpenType table, read as big-endian numbers. A read past its end is nil.
struct FontTable {
  private let bytes: [UInt8]

  /// Nil when `font` has no table named `tag`, four ASCII characters.
  init?(_ tag: String, of font: CTFont) {
    let code = tag.utf8.reduce(CTFontTableTag(0)) { $0 << 8 | CTFontTableTag($1) }
    guard let data = CTFontCopyTable(font, code, []) else { return nil }
    bytes = [UInt8](data as Data)
  }

  func unsigned(at offset: Int) -> Int? {
    guard offset >= 0, offset + 1 < bytes.count else { return nil }
    return Int(bytes[offset]) << 8 | Int(bytes[offset + 1])
  }

  func signed(at offset: Int) -> Int? {
    unsigned(at: offset).map { Int(Int16(truncatingIfNeeded: $0)) }
  }
}
