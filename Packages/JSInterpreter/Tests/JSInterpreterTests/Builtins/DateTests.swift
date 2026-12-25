import Foundation
import JSInterpreter
import Testing

/// Date objects (ECMA-262 section 21.4). Local time runs in a fixed time
/// zone, so the results do not depend on the machine's.
@Suite struct DateTests {
  @Test(arguments: [
    ("typeof Date.now()", "number"),
    ("Date.UTC(2000, 0)", "946684800000"),
    ("Date.UTC(99, 11, 31, 23, 59, 59, 999)", "946684799999"),
    ("Date.UTC(275760, 8, 13, 0, 0, 0, 1)", "NaN"),
    ("Date.UTC(-271821, 3, 20)", "-8640000000000000"),
    ("Date.UTC(2016, 1, 29.9)", "1456704000000"),
    ("new Date(8.64e15 + 1).getTime()", "NaN"),
    ("1 / new Date(-0).getTime()", "Infinity"),
    ("new Date(new Date(5)).valueOf()", "5"),
    ("Object.prototype.toString.call(new Date(0))", "[object Date]"),
    ("typeof Date()", "string"),
    ("new Date(Date.UTC(2024, 1, 29, 13, 45, 30, 250)).getUTCDate()", "29"),
    ("new Date(Date.UTC(2024, 1, 29, 13, 45, 30, 250)).getUTCDay()", "4"),
    ("new Date(Date.UTC(2024, 1, 29, 13, 45, 30, 250)).getUTCMonth()", "1"),
    ("new Date(Date.UTC(2024, 1, 29, 13, 45, 30, 250)).getUTCFullYear()", "2024"),
    ("new Date(Date.UTC(2024, 1, 29, 13, 45, 30, 250)).getUTCHours()", "13"),
    ("new Date(Date.UTC(2024, 1, 29, 13, 45, 30, 250)).getUTCMinutes()", "45"),
    ("new Date(Date.UTC(2024, 1, 29, 13, 45, 30, 250)).getUTCSeconds()", "30"),
    ("new Date(Date.UTC(2024, 1, 29, 13, 45, 30, 250)).getUTCMilliseconds()", "250"),
    ("new Date(-1).getUTCFullYear()", "1969"),
    ("new Date(NaN).getUTCDate()", "NaN"),
    ("try { Date.prototype.getTime() } catch (e) { e instanceof TypeError }", "true"),
    ("new Date(0)[Symbol.toPrimitive]('number')", "0"),
    ("try { new Date(0)[Symbol.toPrimitive]('x') } catch (e) { e instanceof TypeError }", "true"),
  ])
  func dates(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("var d = new Date(0); d.setUTCHours(25); d.getTime()", "90000000"),
    ("new Date(NaN).setUTCFullYear(2000)", "946684800000"),
    ("new Date(NaN).setUTCDate(1)", "NaN"),
    ("new Date(0).setUTCMonth(1, 2)", "2764800000"),
    ("new Date(0).setTime('5')", "5"),
    ("var d = new Date(0); d.setUTCMilliseconds(8.64e15 + 1); d.getTime()", "NaN"),
    ("Date.prototype.setHours.length + Date.prototype.setUTCSeconds.length", "6"),
  ])
  func setters(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("new Date(0).toISOString()", "1970-01-01T00:00:00.000Z"),
    ("new Date(8.64e15).toISOString()", "+275760-09-13T00:00:00.000Z"),
    ("new Date(-62198755200000).toISOString()", "-000001-01-01T00:00:00.000Z"),
    ("new Date(0).toUTCString()", "Thu, 01 Jan 1970 00:00:00 GMT"),
    ("Date.prototype.toGMTString === Date.prototype.toUTCString", "true"),
    ("new Date(NaN).toString()", "Invalid Date"),
    ("try { new Date(NaN).toISOString() } catch (e) { e instanceof RangeError }", "true"),
    ("new Date(NaN).toJSON()", "null"),
    ("JSON.stringify([new Date(0)])", "[\"1970-01-01T00:00:00.000Z\"]"),
  ])
  func strings(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("Date.parse('2000-01-01T00:00:00.5Z')", "946684800500"),
    ("Date.parse('2000-02-30')", "NaN"),
    ("Date.parse('+002000-01-01T00:00Z')", "946684800000"),
    ("Date.parse('-000000-01-01T00:00Z')", "NaN"),
    ("Date.parse('2000-01-01T24:00Z')", "946771200000"),
    ("Date.parse('2000-01-01T24:01Z')", "NaN"),
    ("Date.parse('2000-01-01T01:00+01:00')", "946684800000"),
    ("Date.parse('2000-01-01T01:00-01')", "NaN"),
    ("Date.parse('Thu, 01 Jan 1970 00:00:00 GMT')", "0"),
    ("Date.parse('Thu Jan 01 1970 00:00:00 GMT+0100 (Central European Time)')", "-3600000"),
    ("Date.parse('nonsense')", "NaN"),
    ("new Date('1970-01-01').getTime()", "0"),
  ])
  func parsing(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("new Date(2024, 0, 15).getTime()", "1705294800000"),
    ("new Date(2024, 6, 15).getTime()", "1721016000000"),
    ("new Date(Date.UTC(2024, 0, 15)).getHours()", "19"),
    ("new Date(Date.UTC(2024, 0, 15)).getDate()", "14"),
    ("new Date(Date.UTC(2024, 0, 15)).getDay()", "0"),
    ("new Date(0).getTimezoneOffset()", "300"),
    ("new Date(Date.UTC(2024, 6, 1)).getTimezoneOffset()", "240"),
    // 2:30 on the day clocks spring forward does not exist: the offset
    // before the transition applies, so it is 3:30 daylight time.
    ("new Date(2024, 2, 10, 2, 30).getHours()", "3"),
    // 1:30 on the day clocks fall back happens twice: the earlier is chosen.
    ("new Date(2024, 10, 3, 1, 30).getTimezoneOffset()", "240"),
    ("new Date(0).toString()", "Wed Dec 31 1969 19:00:00 GMT-0500 (Eastern Standard Time)"),
    ("new Date(0) + ''", "Wed Dec 31 1969 19:00:00 GMT-0500 (Eastern Standard Time)"),
    ("new Date(0).toDateString()", "Wed Dec 31 1969"),
    ("new Date(0).toTimeString()", "19:00:00 GMT-0500 (Eastern Standard Time)"),
    ("Date.parse(new Date(0).toString())", "0"),
    ("Date.parse('2024-07-15T00:00')", "1721016000000"),
    ("Date.parse('7/15/2024')", "1721016000000"),
    ("Date.parse('Jul 15 2024 3:00 PM')", "1721070000000"),
    ("Date.parse('2024-7-15 15:00')", "1721070000000"),
    ("Date.parse('+002024-07-15 0:0:0.5')", "1721016000500"),
    ("Date.parse('2024-07-15 00:00-04')", "1721016000000"),
    ("Date.parse('2024-07-15T0:00')", "NaN"),
    ("Date.parse('2024-13-15 00:00')", "NaN"),
    ("Date.parse('2024/07/15') === Date.parse('7/15/2024')", "true"),
    ("Date.parse('99/1/99') + Date.parse('13/13/13')", "NaN"),
    ("var d = new Date(2024, 0, 31); d.setMonth(1); d.getDate()", "2"),
    ("var d = new Date(2024, 2, 10); d.setHours(2, 30); d.getHours()", "3"),
    ("new Date(0).getYear()", "69"),
    ("var d = new Date(0); d.setYear(99); d.getFullYear()", "1999"),
    ("var d = new Date(NaN); d.setYear(2000); d.getMonth() + d.getDate()", "1"),
  ])
  func localTime(_ source: String, _ expected: String) throws {
    var runtime = JSRuntime()
    runtime.timeZone = try #require(TimeZone(identifier: "America/New_York"))
    #expect(evaluate(source, in: &runtime) == expected)
  }
}
