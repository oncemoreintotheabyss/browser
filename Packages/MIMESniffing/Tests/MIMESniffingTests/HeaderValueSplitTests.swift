import MIMESniffing
import Testing

/// Fetch's "get, decode, and split", public for packages that split other headers' values.
@Suite struct HeaderValueSplitTests {
  @Test(arguments: [
    ("SAMEORIGIN", ["SAMEORIGIN"]),
    (",SAMEORIGIN,,DENY,", ["", "SAMEORIGIN", "", "DENY", ""]),
    ("  SAMEORIGIN,    DENY", ["SAMEORIGIN", "DENY"]),
    ("\"SAMEORIGIN,DENY\"", ["\"SAMEORIGIN,DENY\""]),
    ("\u{0B}DENY", ["\u{0B}DENY"]),
    ("", [""]),
  ])
  func splitsAtCommasOutsideQuotedStrings(value: String, expected: [String]) {
    #expect(MIMEType.splitHeaderValue(value) == expected)
  }
}
