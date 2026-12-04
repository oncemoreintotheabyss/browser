/// What the line breaking rules see in place of characters: a base
/// character with the combining marks attached to it (rule LB9), carrying
/// the base's resolved class and the few other properties the rules ask
/// about.
struct LineBreakUnit: Sendable {
  /// The index of the base character in the text.
  var index: Int

  /// The class after rules LB1, LB9, and LB10.
  var breakClass: LineBreakClass

  /// East_Asian_Width Fullwidth, Wide, or Halfwidth.
  var isEastAsian = false

  /// A quotation mark (QU) that is initial punctuation (Pi).
  var isInitialQuotation = false

  /// A quotation mark (QU) that is final punctuation (Pf).
  var isFinalQuotation = false

  /// U+25CC DOTTED CIRCLE, which stands in for an aksara.
  var isDottedCircle = false

  /// An unassigned Extended_Pictographic code point.
  var isUnassignedPictographic = false

  /// Whether the unit's last character is a zero width joiner.
  var endsWithJoiner = false

  /// AK, AS, or the dotted circle: what rule LB28a writes as
  /// `(AK | [◌] | AS)`.
  var isAksaraBase: Bool {
    breakClass == .aksara || breakClass == .aksaraStart || isDottedCircle
  }

  /// AK or the dotted circle.
  var isAksaraOrDottedCircle: Bool {
    breakClass == .aksara || isDottedCircle
  }
}

/// Rules LB1, LB9, and LB10: turns characters into the units the remaining
/// rules work on.
struct LineBreakUnitBuilder {
  /// Whether CJ (small kana and the like) resolves to NS, so that a line
  /// cannot start with one. That is the algorithm's default and CSS's
  /// `line-break: strict`. Otherwise CJ resolves to ID.
  var treatsConditionalStartersAsNonstarters = true

  /// CSS `word-break`. `normal` is the untailored algorithm.
  var wordBreak = WordBreak.normal

  func units(of scalars: [Unicode.Scalar]) -> [LineBreakUnit] {
    var units: [LineBreakUnit] = []
    for (index, scalar) in scalars.enumerated() {
      let breakClass = resolvedClass(of: scalar)
      let isMark = breakClass == .combiningMark || breakClass == .zeroWidthJoiner
      if isMark, let last = units.last, !last.breakClass.rejectsCombiningMarks {
        units[units.count - 1].endsWithJoiner = breakClass == .zeroWidthJoiner
        continue
      }
      guard !isMark else {
        var unit = LineBreakUnit(index: index, breakClass: .alphabetic)
        unit.endsWithJoiner = breakClass == .zeroWidthJoiner
        units.append(unit)
        continue
      }
      units.append(unit(for: scalar, at: index, breakClass: tailoredClass(breakClass)))
    }
    return units
  }

  /// CSS `word-break`, as CSS Text defines it in terms of this algorithm's
  /// classes: `break-all` treats letters and digits as ideographs, between
  /// which a line may break; `keep-all` treats ideographs and Korean
  /// syllables as letters, between which it may not.
  private func tailoredClass(_ breakClass: LineBreakClass) -> LineBreakClass {
    switch (wordBreak, breakClass) {
    case (.breakAll, .alphabetic), (.breakAll, .hebrewLetter), (.breakAll, .numeric): .ideographic
    case (.keepAll, .ideographic): .alphabetic
    case (.keepAll, let other) where other.isHangul: .alphabetic
    default: breakClass
    }
  }

  /// Rule LB1: the classes that need context this algorithm does not have
  /// are given a fixed class.
  private func resolvedClass(of scalar: Unicode.Scalar) -> LineBreakClass {
    switch scalar.lineBreakClass {
    case .ambiguous, .surrogate, .unknown: .alphabetic
    case .complexContext: scalar.isNonspacingOrSpacingMark ? .combiningMark : .alphabetic
    case .conditionalJapaneseStarter:
      treatsConditionalStartersAsNonstarters ? .nonstarter : .ideographic
    case let other: other
    }
  }

  private func unit(for scalar: Unicode.Scalar, at index: Int, breakClass: LineBreakClass)
    -> LineBreakUnit
  {
    var unit = LineBreakUnit(index: index, breakClass: breakClass)
    unit.isEastAsian = scalar.isEastAsian
    unit.isDottedCircle = scalar.value == 0x25CC
    unit.isUnassignedPictographic = scalar.isUnassignedPictographic
    if breakClass == .quotation {
      unit.isInitialQuotation = scalar.isInitialPunctuation
      unit.isFinalQuotation = scalar.isFinalPunctuation
    }
    return unit
  }
}
