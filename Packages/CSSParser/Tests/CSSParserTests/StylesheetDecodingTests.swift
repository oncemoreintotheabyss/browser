import CSSParser
import Foundation
import Testing
import TextEncoding

/// CSS Syntax 3, section 3.2, "decode" a stylesheet's bytes, against the
/// stylesheets in `Tests/Fixtures/Decoding/`. Each one says `é` in the
/// encoding its name gives.
struct StylesheetDecodingTests {
  static let expected = "p::after { content: \"é\" }\n"

  @Test
  func utf8IsTheLastFallback() throws {
    let text = CSSStylesheetDecoding.decode(try Self.bytes(of: "utf-8"))

    #expect(text == Self.expected)
  }

  @Test
  func theProtocolEncodingComesFirst() throws {
    let text = CSSStylesheetDecoding.decode(
      try Self.bytes(of: "charset-rule-utf-16"), protocolEncodingLabel: "windows-1252")

    #expect(text.hasSuffix("\"Ã©\" }\n"))
  }

  @Test
  func anUnknownProtocolEncodingIsIgnored() throws {
    let text = CSSStylesheetDecoding.decode(
      try Self.bytes(of: "charset-rule-latin-1"), protocolEncodingLabel: "no-such-encoding")

    #expect(text == "@charset \"iso-8859-1\";\n" + Self.expected)
  }

  @Test
  func aCharsetRuleComesNext() throws {
    let text = CSSStylesheetDecoding.decode(
      try Self.bytes(of: "charset-rule-latin-1"), environmentEncoding: .utf8)

    #expect(text == "@charset \"iso-8859-1\";\n" + Self.expected)
  }

  @Test
  func aCharsetRuleForUTF16MeansUTF8() throws {
    let text = CSSStylesheetDecoding.decode(
      try Self.bytes(of: "charset-rule-utf-16"), environmentEncoding: .windows1252)

    #expect(text == "@charset \"utf-16le\";\n" + Self.expected)
  }

  @Test
  func aCharsetRuleWithAnUnknownLabelFallsToTheEnvironment() throws {
    let text = CSSStylesheetDecoding.decode(
      try Self.bytes(of: "charset-rule-unknown"), environmentEncoding: .windows1252)

    #expect(text == "@charset \"no-such-encoding\";\n" + Self.expected)
  }

  @Test
  func aCharsetRuleCountsOnlyWithDoubleQuotes() throws {
    let text = CSSStylesheetDecoding.decode(try Self.bytes(of: "charset-rule-single-quotes"))

    #expect(text == "@charset 'iso-8859-1';\np::after { content: \"\u{FFFD}\" }\n")
  }

  @Test
  func theEnvironmentEncodingComesBeforeUTF8() throws {
    let text = CSSStylesheetDecoding.decode(
      try Self.bytes(of: "latin-1-without-hints"), environmentEncoding: .windows1252)

    #expect(text == Self.expected)
  }

  @Test
  func aByteOrderMarkWinsOverEverything() throws {
    let text = CSSStylesheetDecoding.decode(
      try Self.bytes(of: "byte-order-mark-utf-16le"),
      protocolEncodingLabel: "windows-1252",
      environmentEncoding: .windows1252)

    #expect(text == Self.expected)
  }

  static func bytes(of name: String) throws -> [UInt8] {
    let file = TokenizerFixtureTests.fixtures.appending(path: "Decoding/\(name).css")
    return Array(try Data(contentsOf: file))
  }
}
