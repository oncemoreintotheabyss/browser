/// ParseTemporalDurationString's grammar: an ISO 8601 duration such as
/// "-P1Y2M3W4DT5H6M7.008S", read into a Duration Record.
///
/// Temporal section 7.5.17: <https://tc39.es/proposal-temporal/#sec-temporal-parsetemporaldurationstring>
struct DurationStringParser {
  private let bytes: [UInt8]
  private var position = 0
  private var record = DurationRecord()
  private var hasComponent = false

  /// The duration `text` spells, or nil when it is not a duration string.
  /// The record may still be out of range.
  static func parse(_ text: String) -> DurationRecord? {
    guard text.utf8.allSatisfy({ $0 < 0x80 }) else { return nil }
    var parser = DurationStringParser(bytes: Array(text.utf8))
    return parser.parse()
  }

  private init(bytes: [UInt8]) {
    self.bytes = bytes
  }

  private mutating func parse() -> DurationRecord? {
    let isNegative = consume("-")
    if !isNegative { _ = consume("+") }
    guard consume("P") else { return nil }
    guard parseComponents("YMWD", units: [.year, .month, .week, .day], allowsFraction: false)
    else { return nil }
    if consume("T") {
      let hadComponent = hasComponent
      hasComponent = false
      guard
        parseComponents("HMS", units: [.hour, .minute, .second], allowsFraction: true),
        hasComponent
      else { return nil }
      hasComponent = hadComponent || hasComponent
    }
    guard position == bytes.count, hasComponent else { return nil }
    return isNegative ? record.negated : record
  }

  /// Digits and a designator, repeatedly, with the designators in the
  /// order `designators` gives; a fraction ends the section.
  private mutating func parseComponents(
    _ designators: String, units: [TemporalUnit], allowsFraction: Bool
  ) -> Bool {
    var next = 0
    let letters = Array(designators.utf8)
    while position < bytes.count, isDigit(bytes[position]) {
      let whole = digits()
      let fraction = allowsFraction ? fractionDigits() : nil
      if fraction == [] { return false }
      guard position < bytes.count,
        let found = letters[next...].firstIndex(of: uppercased(bytes[position]))
      else { return false }
      position += 1
      next = found + 1
      hasComponent = true
      record.values[units[found].rawValue] = Double(String(decoding: whole, as: UTF8.self)) ?? 0
      if let fraction {
        spread(fraction, below: units[found])
        return position == bytes.count
      }
    }
    return true
  }

  /// A fraction of `unit`, as the smaller units' whole amounts.
  private mutating func spread(_ fraction: [UInt8], below unit: TemporalUnit) {
    let padded = fraction + Array(repeating: UInt8(ascii: "0"), count: 9 - fraction.count)
    let billionths = Int128(String(decoding: padded, as: UTF8.self)) ?? 0
    var remainder = billionths * unit.nanoseconds / 1_000_000_000
    for smaller in TemporalUnit.allCases where smaller > unit {
      record.values[smaller.rawValue] = Double(remainder / smaller.nanoseconds)
      remainder %= smaller.nanoseconds
    }
  }

  private mutating func digits() -> ArraySlice<UInt8> {
    let start = position
    while position < bytes.count, isDigit(bytes[position]) { position += 1 }
    return bytes[start..<position]
  }

  /// The digits after a "." or ",", nil when there is none, and empty
  /// when they are missing or more than nine.
  private mutating func fractionDigits() -> [UInt8]? {
    guard consume(".") || consume(",") else { return nil }
    let fraction = digits()
    return fraction.count > 9 ? [] : Array(fraction)
  }

  /// Consumes `character`, in either case, when it comes next.
  private mutating func consume(_ character: Character) -> Bool {
    guard position < bytes.count, uppercased(bytes[position]) == character.asciiValue else {
      return false
    }
    position += 1
    return true
  }

  private func isDigit(_ byte: UInt8) -> Bool {
    byte >= UInt8(ascii: "0") && byte <= UInt8(ascii: "9")
  }

  private func uppercased(_ byte: UInt8) -> UInt8 {
    byte >= UInt8(ascii: "a") && byte <= UInt8(ascii: "z") ? byte - 32 : byte
  }
}
