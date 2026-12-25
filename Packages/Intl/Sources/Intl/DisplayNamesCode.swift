extension DisplayNames {
  /// The date and time fields Intl.DisplayNames names.
  ///
  /// ECMA-402 section 12.5.2, IsValidDateTimeFieldCode: <https://tc39.es/ecma402/#sec-isvaliddatetimefieldcode>
  public static let dateTimeFields: Set<String> = [
    "day", "dayPeriod", "era", "hour", "minute", "month", "quarter", "second", "timeZoneName",
    "weekOfYear", "weekday", "year",
  ]

  /// CanonicalCodeForDisplayNames ( type, code ): the code in canonical
  /// form, or nil where ECMA-402 throws a RangeError.
  ///
  /// ECMA-402 section 12.5.1: <https://tc39.es/ecma402/#sec-canonicalcodefordisplaynames>
  public static func canonicalCode(_ code: String, type: DisplayNamesType) -> String? {
    switch type {
    case .calendar: return canonicalCalendar(code)
    case .currency:
      guard code.count == 3, code.allSatisfy(\.isASCIILetter) else { return nil }
      return code.uppercased()
    case .dateTimeField: return dateTimeFields.contains(code) ? code : nil
    case .language:
      guard let tag = LanguageTag(parsing: code), tag == LanguageTag(identifier: tag.identifier)
      else { return nil }
      return tag.canonicalized.description
    case .region:
      let isRegion =
        (code.count == 2 && code.allSatisfy(\.isASCIILetter))
        || (code.count == 3 && code.allSatisfy(\.isASCIIDigit))
      return isRegion ? code.uppercased() : nil
    case .script:
      guard code.count == 4, code.allSatisfy(\.isASCIILetter) else { return nil }
      return code.prefix(1).uppercased() + code.dropFirst().lowercased()
    }
  }

  /// A calendar as UTS 35's `type` nonterminal writes it, three to eight
  /// letters and digits per subtag, in lowercase.
  private static func canonicalCalendar(_ code: String) -> String? {
    let subtags = code.split(separator: "-", omittingEmptySubsequences: false)
    let isType = subtags.allSatisfy { subtag in
      (3...8).contains(subtag.count) && subtag.allSatisfy { $0.isASCIILetter || $0.isASCIIDigit }
    }
    return isType ? code.lowercased() : nil
  }
}

extension Character {
  fileprivate var isASCIILetter: Bool { isASCII && isLetter }
  fileprivate var isASCIIDigit: Bool { ("0"..."9").contains(self) }
}
