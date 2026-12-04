import TextEncoding

extension Prescan {
  /// What a `meta` tag's attributes have said about the encoding so far. The standard's
  /// "null" is distinct from failure, a `charset` attribute whose value is not a label.
  private enum Charset {
    case encoding(Encoding)
    case failure
    case null
  }

  /// The substeps for a `<meta` tag, with the position on the byte after `<meta`. Returns the
  /// encoding it declares, or `nil` to go on to the next byte.
  mutating func metaEncoding() throws(OutOfBytes) -> Encoding? {
    var attributeNames: Set<String> = []
    var gotPragma = false
    var needPragma: Bool?
    var charset = Charset.null
    while let attribute = try attribute() {
      guard attributeNames.insert(attribute.name).inserted else { continue }
      switch attribute.name {
      case "charset":
        charset = Encoding(label: attribute.value).map(Charset.encoding) ?? .failure
        needPragma = false
      case "content":
        if case .null = charset, let encoding = MetaContentCharset.encoding(in: attribute.value) {
          charset = .encoding(encoding)
          needPragma = true
        }
      case "http-equiv":
        if attribute.value == "content-type" { gotPragma = true }
      default:
        break
      }
    }
    guard let needPragma, !needPragma || gotPragma, case .encoding(let encoding) = charset else {
      return nil
    }
    return Self.declared(encoding)
  }

  /// Steps 14 and 15: a document that can be prescanned is not UTF-16, and x-user-defined is
  /// read as windows-1252.
  private static func declared(_ encoding: Encoding) -> Encoding {
    switch encoding {
    case .utf16BE, .utf16LE: .utf8
    case .xUserDefined: .windows1252
    default: encoding
    }
  }
}
