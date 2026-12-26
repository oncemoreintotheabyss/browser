import Testing

/// Temporal.ZonedDateTime.prototype.getTimeZoneTransition in named time
/// zones: the time zone database's offset changes, before and after.
@Suite struct TimeZoneTransitionTests {
  static func transition(_ epochSeconds: String, _ zone: String, _ direction: String) -> String? {
    let zoned = "new Temporal.ZonedDateTime(\(epochSeconds)n * 1000000000n, '\(zone)')"
    return evaluate("String(\(zoned).getTimeZoneTransition('\(direction)')?.epochNanoseconds)")
  }

  @Test func nextIsTheFirstOffsetChangeAfter() {
    let next = Self.transition("1555448460", "America/New_York", "next")
    #expect(next == "1572760800000000000")
  }

  @Test func previousIsTheLastOffsetChangeBefore() {
    let previous = Self.transition("1591909260", "Europe/London", "previous")
    #expect(previous == "1585443600000000000")
  }

  @Test func historicalTransitionsComeFromTheDatabase() {
    #expect(Self.transition("-5364662400", "America/New_York", "next") == "-2717650800000000000")
    let london = Self.transition("-3849984000", "Europe/London", "previous")
    #expect(london == "-3852662325000000000")
  }

  @Test func aRuleChangeWithoutAnOffsetChangeIsNotATransition() {
    #expect(Self.transition("0", "Europe/London", "previous") == "-59004000000000000")
  }

  @Test func transitionsFarInTheFutureFollowTheZonesRules() {
    let next = Self.transition("100000000000", "America/New_York", "next")
    let previous = Self.transition("100000000000", "America/New_York", "previous")
    #expect(next != "undefined" && previous != "undefined")
  }

  @Test func aZoneWithoutDaylightSavingTimeHasNoNextTransition() {
    #expect(Self.transition("1718452800", "Asia/Kolkata", "next") == "undefined")
    #expect(Self.transition("1718452800", "Asia/Kolkata", "previous") != "undefined")
    #expect(Self.transition("-3786825600", "Asia/Riyadh", "previous") == "undefined")
  }

  @Test func theLimitsHaveNoTransitionBeyondThem() {
    #expect(Self.transition("8640000000000", "America/New_York", "next") == "undefined")
    #expect(Self.transition("-8640000000000", "America/New_York", "previous") == "undefined")
  }
}
