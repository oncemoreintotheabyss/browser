import Foundation

/// When an article was published, as its page states it: mostly an ISO 8601 date or time, but
/// some pages write it another way.
struct PublishedDate {
  private let stated: String

  init(_ stated: String) {
    self.stated = stated
  }

  /// The day, written for the reader, or what the page says when it is in no form known here.
  func text(locale: Locale, timeZone: TimeZone) -> String {
    let moment = [Self.moment, Self.momentWithFraction].lazy
      .compactMap { try? Date(stated, strategy: $0) }
      .first
    if let moment { return Self.text(of: moment, locale: locale, timeZone: timeZone) }
    // A day, or a time without a time zone: the day it says, wherever the reader is.
    if let day = try? Date(String(stated.prefix(10)), strategy: Self.day) {
      return Self.text(of: day, locale: locale, timeZone: .gmt)
    }
    return stated
  }

  private static func text(of date: Date, locale: Locale, timeZone: TimeZone) -> String {
    var style = Date.FormatStyle(date: .long, time: .omitted, locale: locale)
    style.timeZone = timeZone
    return date.formatted(style)
  }

  private static let day = Date.ISO8601FormatStyle(timeZone: .gmt).year().month().day()
  private static let moment = Date.ISO8601FormatStyle()
  private static let momentWithFraction = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
}
