import Testing

@testable import TextEncoding

@Suite struct EncodingLabelTests {
  @Test func everyLabelInTheStandardNamesItsEncoding() throws {
    for entry in try SpecEncodings().entries {
      for label in entry.labels {
        #expect(Encoding(label: label)?.name == entry.name, "label \(label)")
      }
    }
  }

  @Test func thereAreNoLabelsBeyondTheStandard() throws {
    let specLabels = try SpecEncodings().entries.flatMap(\.labels)
    #expect(Encoding.labels.keys.sorted() == specLabels.sorted())
  }

  @Test func lowercasedNameIsALabel() {
    for encoding in Encoding.allCases {
      #expect(Encoding(label: encoding.name.lowercased()) == encoding)
    }
  }

  @Test func matchingIsASCIICaseInsensitive() {
    #expect(Encoding(label: "UTF-8") == .utf8)
    #expect(Encoding(label: "Shift_JIS") == .shiftJIS)
    #expect(Encoding(label: "wInDoWs-1252") == .windows1252)
  }

  @Test func leadingAndTrailingASCIIWhitespaceIsRemoved() {
    for whitespace in [" ", "\t", "\n", "\u{0C}", "\r"] {
      #expect(Encoding(label: whitespace + "utf-8") == .utf8)
      #expect(Encoding(label: "utf-8" + whitespace) == .utf8)
      #expect(Encoding(label: whitespace + "utf-8" + whitespace) == .utf8)
    }
    #expect(Encoding(label: " \t\n\u{0C}\rlatin1\r\u{0C}\n\t ") == .windows1252)
  }

  @Test func whitespaceInsideALabelIsNotRemoved() {
    #expect(Encoding(label: "utf -8") == nil)
  }

  @Test func otherWhitespaceIsNotRemoved() {
    #expect(Encoding(label: "\u{0B}utf-8") == nil)
    #expect(Encoding(label: "\u{A0}utf-8") == nil)
    #expect(Encoding(label: "utf-8\u{2028}") == nil)
    #expect(Encoding(label: "\u{0}utf-8") == nil)
  }

  @Test func caseFoldingIsASCIIOnly() {
    // U+212A KELVIN SIGN lowercases to "k" and U+017F LONG S uppercases to "S" in Unicode.
    #expect(Encoding(label: "\u{212A}oi8-r") == nil)
    #expect(Encoding(label: "i\u{017F}o-8859-2") == nil)
  }

  @Test func unknownLabelsFail() {
    #expect(Encoding(label: "") == nil)
    #expect(Encoding(label: "   ") == nil)
    #expect(Encoding(label: "utf-7") == nil)
    #expect(Encoding(label: "utf-32") == nil)
    #expect(Encoding(label: "utf-8;") == nil)
  }
}
