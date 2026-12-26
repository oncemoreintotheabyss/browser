/// An ISO date and the calendar it is reckoned in, by its canonical name:
/// what a PlainDate, PlainYearMonth, or PlainMonthDay holds.
struct CalendarISODate: Equatable {
  var date: ISODate
  var calendar: String
}
