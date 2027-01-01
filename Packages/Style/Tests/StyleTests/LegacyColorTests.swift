import StyleOutput
import Testing

@testable import Style

/// The steps of HTML's "rules for parsing a legacy color value", one by one.
struct LegacyColorTests {
  @Test(arguments: [
    ("red", 0xFF0000),
    (" NaVy\n", 0x000080),
    ("#F60", 0xFF6600),
    ("#ff6600", 0xFF6600),
    ("ff6600", 0xFF6600),
    // Three digits without "#" are one for each component.
    ("f60", 0x0F0600),
    // Padded to a multiple of three.
    ("ff66", 0xFF6600),
    ("#", 0x000000),
    ("   ", 0x000000),
    // "c00c0000000" and a zero more: c00c, 0000, 0000.
    ("chucknorris", 0xC00000),
    // Zeros every component starts with go first.
    ("000100020003", 0x010203),
    // Ten digits each: the last eight count.
    ("ff12345678ff23456789ff34567890", 0x122334),
    // Outside the basic multilingual plane: two zeros each.
    ("💩f💩", 0x00F000),
    // System colors are not names here: b000, 00fa, ce00.
    ("ButtonFace", 0xB000CE),
  ])
  func parses(text: String, expected: Int) throws {
    #expect(LegacyColor.parse(text) == AbsoluteColor(rgb: UInt32(expected)))
  }

  @Test(arguments: ["", "transparent", " TRANSPARENT "])
  func fails(text: String) {
    #expect(LegacyColor.parse(text) == nil)
  }

  @Test func readsOnly128Characters() {
    let text = String(repeating: "1", count: 128) + "ffffffff"
    #expect(LegacyColor.parse(text) == AbsoluteColor(rgb: 0x111111))
  }
}
