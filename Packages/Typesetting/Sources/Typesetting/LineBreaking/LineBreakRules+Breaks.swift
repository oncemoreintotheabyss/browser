/// Rules LB4 to LB12a: hard breaks, spaces, and the characters that glue
/// their neighbors together.
extension LineBreakRules {
  /// LB4: `BK !`
  /// LB5: `CR × LF`, `CR !`, `LF !`, `NL !`
  /// LB6: `× (BK | CR | LF | NL)`
  func hardBreakRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    switch (boundary.before.breakClass, boundary.after.breakClass) {
    case (.mandatoryBreak, _): .mandatory
    case (.carriageReturn, .lineFeed): .prohibited
    case (.carriageReturn, _), (.lineFeed, _), (.nextLine, _): .mandatory
    case (_, .carriageReturn), (_, .lineFeed), (_, .mandatoryBreak), (_, .nextLine): .prohibited
    default: nil
    }
  }

  /// LB7: `× SP`, `× ZW`
  /// LB8: `ZW SP* ÷`
  /// LB8a: `ZWJ ×`
  func spaceRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    let after = boundary.after.breakClass
    if after == .space || after == .zeroWidthSpace {
      return .prohibited
    }
    if let index = boundary.indexBeforeSpaces, units[index].breakClass == .zeroWidthSpace {
      return .allowed
    }
    return boundary.before.endsWithJoiner ? .prohibited : nil
  }

  /// LB11: `× WJ`, `WJ ×`
  /// LB12: `GL ×`
  /// LB12a: `[^SP BA HY HH] × GL`
  func joiningRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    switch (boundary.before.breakClass, boundary.after.breakClass) {
    case (.wordJoiner, _), (_, .wordJoiner): .prohibited
    case (.glue, _): .prohibited
    case (.breakAfter, .glue), (.hyphen, .glue), (.space, .glue), (.unambiguousHyphen, .glue): nil
    case (_, .glue): .prohibited
    default: nil
    }
  }
}
