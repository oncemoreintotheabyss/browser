import Intl
import Testing

@Suite struct NumberGroupingTests {
  let western = NumberPattern(parsing: "#,##0.###")
  let indian = NumberPattern(parsing: "#,##,##0.###")

  @Test func groupsAreOfThePrimarySize() {
    #expect(
      western.groups(of: "1234567", grouping: .always, minimumGroupingDigits: 1) == [
        "1", "234", "567",
      ])
  }

  @Test func groupsAfterTheFirstAreOfTheSecondarySize() {
    #expect(
      indian.groups(of: "1234567", grouping: .always, minimumGroupingDigits: 1) == [
        "12", "34", "567",
      ])
  }

  @Test func autoGroupsFromTheLocalesMinimum() {
    #expect(western.groups(of: "1234", grouping: .auto, minimumGroupingDigits: 2) == ["1234"])
    #expect(
      western.groups(of: "12345", grouping: .auto, minimumGroupingDigits: 2) == ["12", "345"])
    #expect(western.groups(of: "1234", grouping: .auto, minimumGroupingDigits: 1) == ["1", "234"])
  }

  @Test func min2GroupsFromTwoDigitsBeforeTheFirstSeparator() {
    #expect(western.groups(of: "1234", grouping: .min2, minimumGroupingDigits: 1) == ["1234"])
    #expect(
      western.groups(of: "12345", grouping: .min2, minimumGroupingDigits: 1) == ["12", "345"])
  }

  @Test func alwaysIgnoresTheLocalesMinimum() {
    #expect(
      western.groups(of: "1234", grouping: .always, minimumGroupingDigits: 2) == ["1", "234"])
  }

  @Test func neverWritesOneGroup() {
    #expect(
      western.groups(of: "1234567", grouping: .never, minimumGroupingDigits: 1) == ["1234567"])
  }

  @Test func aPatternWithoutSeparatorsWritesOneGroup() {
    let pattern = NumberPattern(parsing: "0.###")
    #expect(
      pattern.groups(of: "1234567", grouping: .always, minimumGroupingDigits: 1) == ["1234567"])
  }

  @Test func shortNumbersAreOneGroup() {
    #expect(western.groups(of: "123", grouping: .always, minimumGroupingDigits: 1) == ["123"])
  }
}
