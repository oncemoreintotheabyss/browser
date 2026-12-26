/// An ISO date and time and the calendar it is reckoned in, by its
/// canonical name: what a PlainDateTime holds.
struct CalendarISODateTime: Equatable {
  var dateTime: ISODateTime
  var calendar: String
}
