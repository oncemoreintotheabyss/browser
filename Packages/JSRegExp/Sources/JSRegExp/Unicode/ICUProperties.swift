import ICU

/// The characters with a Unicode property, read from the system's ICU.
///
/// Apple's ICU gives some of Apple's private use characters (in U+F700 to U+F8FF, such as the Apple
/// logo) properties of their own. The Unicode Character Database gives every private use character
/// General_Category Private_Use, Script Unknown, and none of the binary properties of Table 66
/// except Any and Assigned, so the private use ranges are corrected to that here.
enum ICUProperties {
  /// The Private_Use characters (`gc=Co`), which are stable.
  static let privateUse = CodePointSet([0xE000...0xF8FF, 0xF0000...0xFFFFD, 0x100000...0x10FFFD])

  /// The characters whose General_Category is `name` (a canonical value, possibly a group such as
  /// `Letter`).
  static func generalCategory(_ name: String) -> CodePointSet {
    let mask = UInt32(bitPattern: u_getPropertyValueEnum(UCHAR_GENERAL_CATEGORY_MASK, name))
    let privateUseMask = UInt32(
      bitPattern: u_getPropertyValueEnum(UCHAR_GENERAL_CATEGORY_MASK, "Co"))
    let characters = ranges(of: UCHAR_GENERAL_CATEGORY) { mask & (1 << $0) != 0 }
      .subtracting(privateUse)
    return mask & privateUseMask != 0 ? characters.union(privateUse) : characters
  }

  /// The characters whose Script is `name` (a canonical value).
  static func script(_ name: String) -> CodePointSet {
    let code = UInt32(bitPattern: u_getPropertyValueEnum(UCHAR_SCRIPT, name))
    let characters = ranges(of: UCHAR_SCRIPT) { $0 == code }.subtracting(privateUse)
    return name == "Unknown" ? characters.union(privateUse) : characters
  }

  /// The characters with the binary property `name` (a canonical name of Table 66).
  static func binary(_ name: String) -> CodePointSet {
    switch name {
    case "Any": return CodePointSet([0...0x10FFFF])
    case "ASCII": return CodePointSet([0...0x7F])
    case "Assigned": return generalCategory("Unassigned").complement(maximum: 0x10FFFF)
    default: break
    }
    let property = u_getPropertyEnum(name)
    precondition(property != UCHAR_INVALID_CODE, "ICU does not know the property \(name)")
    var ranges: [ClosedRange<UInt32>] = []
    var start: UInt32?
    for character in 0...UInt32(0x110000) {
      let has = character < 0x110000 && u_hasBinaryProperty(UChar32(character), property) != 0
      if has, start == nil {
        start = character
      } else if !has, let first = start {
        ranges.append(first...(character - 1))
        start = nil
      }
    }
    return CodePointSet(ranges).subtracting(privateUse)
  }

  /// The ranges of an enumerated property's map whose values pass `includes`.
  private static func ranges(
    of property: UProperty, where includes: (UInt32) -> Bool
  ) -> CodePointSet {
    var status = U_ZERO_ERROR
    guard let map = u_getIntPropertyMap(property, &status), status.rawValue <= 0 else {
      preconditionFailure("ICU has no map for property \(property.rawValue)")
    }
    var ranges: [ClosedRange<UInt32>] = []
    var start: UChar32 = 0
    var value: UInt32 = 0
    while start <= 0x10FFFF {
      let end = ucpmap_getRange(map, start, UCPMAP_RANGE_NORMAL, 0, nil, nil, &value)
      guard end >= start else { break }
      if includes(value) { ranges.append(UInt32(start)...UInt32(end)) }
      start = end + 1
    }
    return CodePointSet(ranges)
  }
}
