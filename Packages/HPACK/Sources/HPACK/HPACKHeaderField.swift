/// A header field as HPACK carries it: a name and a value, each a sequence of octets.
/// HTTP/2 field names are lowercase; HPACK does not check.
///
/// https://www.rfc-editor.org/rfc/rfc7541#section-1.3
public struct HPACKHeaderField: Sendable, Hashable {
  public var name: [UInt8]
  public var value: [UInt8]
  /// A field that must never be put in a dynamic table, here or by an intermediary: one
  /// whose value an attacker could guess by watching compression (section 7.1.3), such as a
  /// short cookie or an `Authorization` value.
  public var isSensitive: Bool

  public init(name: [UInt8], value: [UInt8], isSensitive: Bool = false) {
    self.name = name
    self.value = value
    self.isSensitive = isSensitive
  }

  /// A field from strings, as their UTF-8 octets.
  public init(name: String, value: String, isSensitive: Bool = false) {
    self.init(name: Array(name.utf8), value: Array(value.utf8), isSensitive: isSensitive)
  }

  /// The size an entry for this field takes in a dynamic table: its name's and value's
  /// lengths and 32 octets of overhead.
  ///
  /// https://www.rfc-editor.org/rfc/rfc7541#section-4.1
  public var tableSize: Int { name.count + value.count + 32 }
}
