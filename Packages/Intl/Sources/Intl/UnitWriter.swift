import Foundation

/// How the unit style writes a unit beside a number: CLDR's pattern for the
/// unit and the number's plural category, or for a unit per another that
/// CLDR has no pattern for, the numerator's pattern put in the
/// denominator's per pattern or in the locale's compound pattern, as ICU
/// does.
///
/// UTS 35 part 6, Compound Units: <https://www.unicode.org/reports/tr35/tr35-general.html#compound-units>
struct UnitWriter {
  let unit: UnitFormatOptions
  let locale: String

  /// The writer of a unit-style format, or nil for another style.
  init?(options: NumberFormatOptions) {
    guard case .unit(let unit) = options.style else { return nil }
    self.unit = unit
    locale = options.locale
  }

  /// The number's pieces in the unit's pattern. `pluralText` is the
  /// number's digits as PluralOperands reads them, which choose the
  /// pattern's plural form; nil for a number that is not finite.
  func parts(of number: [NumberFormatPart], pluralText: String?) -> [NumberFormatPart] {
    let operands = pluralText.flatMap(PluralOperands.init(formatted:))
    let category =
      operands.map { PluralRules.select(locale: locale, type: .cardinal, operands: $0) } ?? "other"
    return AffixText.parts(ofPattern: pattern(category: category), type: .unit, number: number)
  }

  /// The unit's pattern for a plural category, with `{0}` for the number.
  func pattern(category: String) -> String {
    let data = UnitPatternData.standard
    let display = unit.display
    let own = data.pattern(locale: locale, display: display, unit: unit.unit, category: category)
    if let own { return own }
    let pieces = unit.unit.components(separatedBy: "-per-")
    guard pieces.count == 2,
      let numerator = data.pattern(
        locale: locale, display: display, unit: pieces[0], category: category)
    else { return "{0} \(unit.unit)" }
    if let per = data.pattern(locale: locale, display: display, unit: pieces[1], field: "per") {
      return per.replacingOccurrences(of: "{0}", with: numerator)
    }
    let compound =
      data.pattern(locale: locale, display: display, unit: "per", field: "compound") ?? "{0}/{1}"
    return compound.replacingOccurrences(of: "{1}", with: singularName(of: pieces[1]))
      .replacingOccurrences(of: "{0}", with: numerator)
  }

  /// A unit's name for one of it, without the number: its pattern for
  /// `one` with the placeholder taken out.
  private func singularName(of unitName: String) -> String {
    let pattern = UnitPatternData.standard.pattern(
      locale: locale, display: unit.display, unit: unitName, category: "one")
    return (pattern ?? unitName).replacingOccurrences(of: "{0}", with: "")
      .trimmingCharacters(in: .whitespaces)
  }
}
