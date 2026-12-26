/// A month code: the month's number in a common year of its calendar, and
/// whether it is the leap month inserted after that month, written as
/// `M05` or `M05L`.
///
/// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/#sec-temporal-calendar-date-records>
public struct MonthCode: Hashable, Sendable, CustomStringConvertible {
  public let number: Int
  public let isLeap: Bool

  public init(number: Int, isLeap: Bool) {
    self.number = number
    self.isLeap = isLeap
  }

  public var description: String {
    (number < 10 ? "M0" : "M") + String(number) + (isLeap ? "L" : "")
  }
}
