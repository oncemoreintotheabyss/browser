import Testing

@testable import WebURL

@Suite struct PercentEncodeSetTests {
  /// Every printable ASCII character, U+0020 to U+007E.
  private let printableASCII = String(
    String.UnicodeScalarView((0x20...0x7E).map { Unicode.Scalar($0) }))

  /// The printable ASCII characters a set percent-encodes.
  private func encodedPrintableASCII(in set: PercentEncodeSet) -> String {
    printableASCII.filter { set.percentEncode(String($0)) != String($0) }
  }

  @Test func c0ControlSetEncodesNoPrintableASCII() {
    #expect(encodedPrintableASCII(in: .c0Control).isEmpty)
  }

  @Test func fragmentSet() {
    #expect(encodedPrintableASCII(in: .fragment) == " \"<>`")
  }

  @Test func querySet() {
    #expect(encodedPrintableASCII(in: .query) == " \"#<>")
  }

  @Test func specialQuerySet() {
    #expect(encodedPrintableASCII(in: .specialQuery) == " \"#'<>")
  }

  @Test func pathSet() {
    #expect(encodedPrintableASCII(in: .path) == " \"#<>?^`{}")
  }

  @Test func userinfoSet() {
    #expect(encodedPrintableASCII(in: .userinfo) == " \"#/:;<=>?@[\\]^`{|}")
  }

  @Test func componentSet() {
    #expect(encodedPrintableASCII(in: .component) == " \"#$%&+,/:;<=>?@[\\]^`{|}")
  }

  @Test func everySetEncodesControlsAndNonASCII() {
    let sets: [PercentEncodeSet] = [
      .c0Control, .component, .fragment, .path, .query, .specialQuery, .userinfo,
    ]
    for set in sets {
      #expect(set.percentEncode("\u{0}\u{1F}\u{7F}") == "%00%1F%7F")
      #expect(set.percentEncode("\u{E9}") == "%C3%A9")
    }
  }

  // The examples from the standard's table of percent-encode operations.
  @Test func standardExamples() {
    #expect(PercentEncodeSet.userinfo.percentEncode(Unicode.Scalar(0x2261)!) == "%E2%89%A1")
    #expect(PercentEncodeSet.userinfo.percentEncode(Unicode.Scalar(0x203D)!) == "%E2%80%BD")
    #expect(PercentEncodeSet.userinfo.percentEncode("Say what\u{203D}") == "Say%20what%E2%80%BD")
  }
}
