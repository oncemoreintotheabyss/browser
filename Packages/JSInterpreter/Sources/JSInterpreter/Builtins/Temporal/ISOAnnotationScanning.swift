/// An Annotation of a Temporal string: "[key=value]", critical with a
/// "!" after the bracket.
struct ISOAnnotation: Equatable {
  var key: String
  var value: String
  var isCritical: Bool
}

/// The bracketed suffixes of the Temporal grammar (RFC 9557): a time
/// zone annotation, then any other annotations.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-iso8601grammar>
extension ISOStringScanner {
  /// TimeZoneAnnotation: the time zone identifier in "[...]" or "[!...]",
  /// or nil with the cursor left where it was.
  mutating func timeZoneAnnotation() -> String? {
    let start = position
    guard consume("[") else { return nil }
    _ = consume("!")
    guard let identifier = timeZoneIdentifier(), consume("]") else {
      position = start
      return nil
    }
    return identifier
  }

  /// TimeZoneIdentifier: a UTC offset to the minute or an IANA time zone
  /// name, as written.
  mutating func timeZoneIdentifier() -> String? {
    let start = position
    if peek() == UInt8(ascii: "+") || peek() == UInt8(ascii: "-") {
      return utcOffset(subMinutePrecision: false)?.text
    }
    repeat {
      guard ianaNameComponent() else { return nil }
    } while consume("/")
    return text(from: start)
  }

  /// Annotation, or nil when none comes next.
  mutating func annotation() -> ISOAnnotation? {
    guard consume("[") else { return nil }
    let isCritical = consume("!")
    guard let key = annotationKey(), consume("="), let value = annotationValue(), consume("]")
    else { return nil }
    return ISOAnnotation(key: key, value: value, isCritical: isCritical)
  }

  /// TimeZoneIANANameComponent: not "." or "..".
  private mutating func ianaNameComponent() -> Bool {
    let start = position
    guard let first = peek(), Self.isAlpha(first) || "._".utf8.contains(first) else {
      return false
    }
    position += 1
    while let byte = peek(), Self.isTimeZoneCharacter(byte) { position += 1 }
    let component = text(from: start)
    return component != "." && component != ".."
  }

  /// AnnotationKey: a lowercase letter or "_", then those, digits, and
  /// "-".
  private mutating func annotationKey() -> String? {
    let start = position
    guard let first = peek(), Self.isLowercase(first) || first == UInt8(ascii: "_") else {
      return nil
    }
    position += 1
    while let byte = peek(), Self.isKeyCharacter(byte) { position += 1 }
    return text(from: start)
  }

  /// AnnotationValue: letters and digits, in parts joined by "-".
  private mutating func annotationValue() -> String? {
    let start = position
    repeat {
      let partStart = position
      while let byte = peek(), Self.isAlpha(byte) || Self.isDigit(byte) { position += 1 }
      guard position > partStart else { return nil }
    } while consume("-")
    return text(from: start)
  }

  /// TZChar.
  private static func isTimeZoneCharacter(_ byte: UInt8) -> Bool {
    isAlpha(byte) || isDigit(byte) || "._-+".utf8.contains(byte)
  }

  /// AKeyChar.
  private static func isKeyCharacter(_ byte: UInt8) -> Bool {
    isLowercase(byte) || isDigit(byte) || "_-".utf8.contains(byte)
  }

  private static func isLowercase(_ byte: UInt8) -> Bool {
    byte >= UInt8(ascii: "a") && byte <= UInt8(ascii: "z")
  }
}
