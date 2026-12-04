import Testing

@testable import JSRegExp

@Suite struct FlagsTests {
  @Test func readsEveryFlag() throws {
    let flags = try JSRegExpFlags(source: "dgimsuy".utf16)
    #expect(
      flags == [
        .hasIndices, .global, .ignoreCase, .multiline, .dotAll, .unicode, .sticky,
      ])
    #expect(flags.isUnicodeMode)
  }

  @Test func readsNoFlags() throws {
    let flags = try JSRegExpFlags(source: "".utf16)
    #expect(flags.isEmpty)
    #expect(!flags.isUnicodeMode)
  }

  @Test(arguments: ["a", "gg", "uv", "G", "\u{0130}", "i\u{0}"])
  func rejects(_ source: String) {
    #expect(throws: JSRegExpSyntaxError.self) { try JSRegExpFlags(source: source.utf16) }
  }

  @Test func modifiersApplyToFlags() {
    let modifiers = JSRegExpModifiers(added: [.ignoreCase], removed: [.multiline])
    #expect(modifiers.applied(to: [.multiline, .global]) == [.ignoreCase, .global])
  }
}
