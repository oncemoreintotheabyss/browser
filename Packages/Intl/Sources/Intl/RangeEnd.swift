/// One number of a range, its pieces split as ICU's modifiers are for
/// collapsing: the digits in the middle, the sign, currency, percent sign,
/// or compact abbreviation around them, and the unit outermost.
struct RangeEnd {
  var unit = PiecesAround()
  var affix = PiecesAround()
  var digits: [NumberFormatPart] = []
  /// Whether the unit is outside everything else, so that it can be shared.
  var isLayered = true

  init(_ parts: [NumberFormatPart]) {
    let digitsStart = parts.firstIndex { $0.type.isDigits } ?? parts.endIndex
    let digitsEnd = (parts.lastIndex { $0.type.isDigits }).map { $0 + 1 } ?? digitsStart
    digits = Array(parts[digitsStart..<digitsEnd])
    let prefix = Array(parts[..<digitsStart])
    let suffix = Array(parts[digitsEnd...])
    let prefixIsUnit = Self.unitFlags(prefix, literalsFollow: true)
    let suffixIsUnit = Self.unitFlags(suffix, literalsFollow: false)
    isLayered =
      prefixIsUnit == prefixIsUnit.sorted { $0 && !$1 }
      && suffixIsUnit == suffixIsUnit.sorted { !$0 && $1 }
    for (part, isUnit) in zip(prefix, prefixIsUnit) {
      if isUnit { unit.prefix.append(part) } else { affix.prefix.append(part) }
    }
    for (part, isUnit) in zip(suffix, suffixIsUnit) {
      if isUnit { unit.suffix.append(part) } else { affix.suffix.append(part) }
    }
  }

  /// The pieces, leaving out the unit or the affix where they are shared.
  func parts(unit withUnit: Bool, affix withAffix: Bool) -> [NumberFormatPart] {
    let unitPrefix = withUnit ? unit.prefix : []
    let affixPrefix = withAffix ? affix.prefix : []
    let affixSuffix = withAffix ? affix.suffix : []
    let unitSuffix = withUnit ? unit.suffix : []
    return unitPrefix + affixPrefix + digits + affixSuffix + unitSuffix
  }

  /// Whether each piece of a prefix or suffix belongs to the unit. A
  /// literal belongs with the piece it follows in a prefix and the piece it
  /// comes before in a suffix, else with the nearest other piece.
  private static func unitFlags(_ parts: [NumberFormatPart], literalsFollow: Bool) -> [Bool] {
    parts.indices.map { index in
      if parts[index].type != .literal { return parts[index].type == .unit }
      let before = parts[..<index].last { $0.type != .literal }
      let after = parts[(index + 1)...].first { $0.type != .literal }
      let owner = literalsFollow ? (before ?? after) : (after ?? before)
      return owner?.type == .unit
    }
  }
}

/// The pieces of one layer before and after a number.
struct PiecesAround: Equatable {
  var prefix: [NumberFormatPart] = []
  var suffix: [NumberFormatPart] = []

  var isEmpty: Bool { prefix.isEmpty && suffix.isEmpty }

  /// How many code points the pieces write.
  var length: Int { (prefix + suffix).reduce(0) { $0 + $1.value.unicodeScalars.count } }
}

extension NumberFormatPartType {
  /// Whether the piece writes the number itself rather than what is around
  /// it.
  var isDigits: Bool {
    switch self {
    case .decimal, .exponentInteger, .exponentMinusSign, .exponentSeparator, .fraction, .group,
      .infinity, .integer, .nan:
      true
    case .approximatelySign, .compact, .currency, .literal, .minusSign, .percentSign, .plusSign,
      .unit:
      false
    }
  }
}
