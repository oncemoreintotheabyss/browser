import Foundation
import Testing

@testable import HTTPCache

/// RFC 9110 section 5.6.7's three date formats.
@Suite struct HTTPDateTests {
  static let expected = Date(timeIntervalSince1970: 784_111_777)

  @Test(arguments: [
    "Sun, 06 Nov 1994 08:49:37 GMT", "Sunday, 06-Nov-94 08:49:37 GMT",
    "Sun Nov  6 08:49:37 1994",
  ])
  func parsesEachFormat(text: String) {
    #expect(HTTPDate.parse(text) == Self.expected)
  }

  @Test(arguments: [
    "", "0", "-1", "Sun, 06 Nov 1994 08:49:37 PST", "Sun, 32 Nov 1994 08:49:37 GMT",
    "Sun, 06 Nov 1994 8:49:37 GMT", "yesterday",
  ])
  func rejectsWhatIsNotADate(text: String) {
    #expect(HTTPDate.parse(text) == nil)
  }

  @Test func formatsAnIMFFixdate() {
    #expect(HTTPDate.format(Self.expected) == "Sun, 06 Nov 1994 08:49:37 GMT")
  }
}
