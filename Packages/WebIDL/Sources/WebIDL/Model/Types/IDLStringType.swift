/// The string types, each with its IDL spelling as its raw value.
///
/// https://webidl.spec.whatwg.org/#dfn-string-type
public enum IDLStringType: String, Sendable, Codable, Hashable, CaseIterable {
  case byteString = "ByteString"
  case domString = "DOMString"
  case usvString = "USVString"
}
