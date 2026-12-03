/// Bytes and scalar values written as space-separated hexadecimal numbers,
/// the notation the fixtures use.
enum Hexadecimal {
  /// "E2 82 AC" to [0xE2, 0x82, 0xAC]. Traps on anything that is not a byte:
  /// a malformed fixture is a bug in the fixture.
  static func bytes(_ text: String) -> [UInt8] {
    text.split(separator: " ").map { UInt8($0, radix: 16)! }
  }

  /// "€A" to "20AC 41".
  static func scalars(_ string: String) -> String {
    string.unicodeScalars
      .map { String($0.value, radix: 16, uppercase: true) }
      .joined(separator: " ")
  }

  /// "20ac  0041" to "20AC 41".
  static func normalized(_ text: String) -> String {
    text.split(separator: " ")
      .map { String(UInt32($0, radix: 16)!, radix: 16, uppercase: true) }
      .joined(separator: " ")
  }
}
