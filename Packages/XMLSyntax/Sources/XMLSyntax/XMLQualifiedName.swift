/// A name split at its colon, as Namespaces in XML 1.0 reads it
/// (https://www.w3.org/TR/xml-names/#NT-QName).
public struct XMLQualifiedName: Hashable, Sendable {
  /// The part before the colon, when there is one.
  public var prefix: String?
  /// The part after the colon, or the whole name.
  public var localName: String

  public init(prefix: String?, localName: String) {
    self.prefix = prefix
    self.localName = localName
  }

  /// Splits a `Name`, or fails when it is not a `QName`: more than one colon, a colon at
  /// either end, or a local part that does not start as a name may.
  public init?(_ name: String) {
    let parts = name.split(separator: ":", omittingEmptySubsequences: false)
    guard parts.allSatisfy({ !$0.isEmpty }) else { return nil }
    switch parts.count {
    case 1:
      prefix = nil
      localName = name
    case 2:
      prefix = String(parts[0])
      localName = String(parts[1])
    default:
      return nil
    }
    guard let first = localName.unicodeScalars.first, XMLCharacterClasses.isNameStart(first)
    else { return nil }
  }
}
