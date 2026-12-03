/// An encoding defined by the WHATWG Encoding Standard.
///
/// There is one case per encoding in the standard and there are no others:
/// user agents must not support any other encodings.
///
/// https://encoding.spec.whatwg.org/#encodings
public enum Encoding: Sendable, Hashable, CaseIterable {
  case big5
  case eucJP
  case eucKR
  case gb18030
  case gbk
  case ibm866
  case iso2022JP
  case iso8859Part2
  case iso8859Part3
  case iso8859Part4
  case iso8859Part5
  case iso8859Part6
  case iso8859Part7
  case iso8859Part8
  case iso8859Part8I
  case iso8859Part10
  case iso8859Part13
  case iso8859Part14
  case iso8859Part15
  case iso8859Part16
  case koi8R
  case koi8U
  case macintosh
  case replacement
  case shiftJIS
  case utf16BE
  case utf16LE
  case utf8
  case windows874
  case windows1250
  case windows1251
  case windows1252
  case windows1253
  case windows1254
  case windows1255
  case windows1256
  case windows1257
  case windows1258
  case xMacCyrillic
  case xUserDefined

  /// The encoding's name, exactly as the standard writes it, for example
  /// `"UTF-8"`, `"windows-1252"`, or `"Shift_JIS"`.
  ///
  /// The JavaScript `TextDecoder.encoding` getter returns this name ASCII-lowercased.
  public var name: String {
    switch self {
    case .big5: "Big5"
    case .eucJP: "EUC-JP"
    case .eucKR: "EUC-KR"
    case .gb18030: "gb18030"
    case .gbk: "GBK"
    case .ibm866: "IBM866"
    case .iso2022JP: "ISO-2022-JP"
    case .iso8859Part2: "ISO-8859-2"
    case .iso8859Part3: "ISO-8859-3"
    case .iso8859Part4: "ISO-8859-4"
    case .iso8859Part5: "ISO-8859-5"
    case .iso8859Part6: "ISO-8859-6"
    case .iso8859Part7: "ISO-8859-7"
    case .iso8859Part8: "ISO-8859-8"
    case .iso8859Part8I: "ISO-8859-8-I"
    case .iso8859Part10: "ISO-8859-10"
    case .iso8859Part13: "ISO-8859-13"
    case .iso8859Part14: "ISO-8859-14"
    case .iso8859Part15: "ISO-8859-15"
    case .iso8859Part16: "ISO-8859-16"
    case .koi8R: "KOI8-R"
    case .koi8U: "KOI8-U"
    case .macintosh: "macintosh"
    case .replacement: "replacement"
    case .shiftJIS: "Shift_JIS"
    case .utf16BE: "UTF-16BE"
    case .utf16LE: "UTF-16LE"
    case .utf8: "UTF-8"
    case .windows874: "windows-874"
    case .windows1250: "windows-1250"
    case .windows1251: "windows-1251"
    case .windows1252: "windows-1252"
    case .windows1253: "windows-1253"
    case .windows1254: "windows-1254"
    case .windows1255: "windows-1255"
    case .windows1256: "windows-1256"
    case .windows1257: "windows-1257"
    case .windows1258: "windows-1258"
    case .xMacCyrillic: "x-mac-cyrillic"
    case .xUserDefined: "x-user-defined"
    }
  }

  /// The encoding to encode with when this one was used to decode.
  ///
  /// replacement and UTF-16BE/LE have no encoder; their output encoding is UTF-8.
  ///
  /// https://encoding.spec.whatwg.org/#get-an-output-encoding
  public var outputEncoding: Encoding {
    switch self {
    case .replacement, .utf16BE, .utf16LE: .utf8
    default: self
    }
  }
}
