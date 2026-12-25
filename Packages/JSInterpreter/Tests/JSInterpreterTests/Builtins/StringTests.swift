import Testing

/// The String constructor and prototype (ECMA-262 section 22.1).
@Suite struct StringTests {
  @Test(arguments: [
    ("String.fromCharCode(104, 105)", "hi"),
    ("String.fromCodePoint(0x1F600).length", "2"),
    ("String.raw({ raw: ['a', 'b', 'c'] }, 1, 2)", "a1b2c"),
    ("'abc'.at(-1) + 'abc'.charAt(1) + 'abc'.charCodeAt(0)", "cb97"),
    ("'\\u{1F600}'.codePointAt(0)", "128512"),
    ("'abcdef'.slice(-3, -1) + 'abcdef'.substring(4, 1)", "debcd"),
    ("'abcabc'.indexOf('c', 3) + 'abcabc'.lastIndexOf('a')", "8"),
    ("'abc'.includes('bc') && 'abc'.startsWith('ab') && 'abc'.endsWith('c')", "true"),
    ("'5'.padStart(3, '0') + 'x'.padEnd(3, 'ab')", "005xab"),
    ("'ab'.repeat(3)", "ababab"),
    ("'  a \\n'.trim() + '|' + ' a '.trimStart() + '|'", "a|a |"),
    ("'Straße'.toUpperCase()", "STRASSE"),
    ("'ÀB'.toLowerCase()", "àb"),
    ("'ΟΔΟΣ ΣΑ.Σ'.toLowerCase()", "οδος σα.ς"),
    ("'Σ'.toLowerCase() + 'ΣΣ'.toLowerCase()", "σσς"),
    ("'A\\u180EΣ'.toLowerCase()", "a\u{180E}ς"),
    ("'\\u0041\\u030A'.normalize() === '\\u00C5'", "true"),
    ("'a\\uD800'.isWellFormed() + ' ' + 'a\\uD800'.toWellFormed().charCodeAt(1)", "false 65533"),
    (
      "'a-b-c'.split('-').join() + ' ' + 'abc'.split('').length + ' ' + 'a-b'.split('-', 1)",
      "a,b,c 3 a"
    ),
    ("'aaa'.replace('a', 'b') + 'aaa'.replaceAll('a', '$&$&')", "baaaaaaaa"),
    ("'abc'.replace('b', '[$`|$\\']')", "a[a|c]c"),
    ("'abc'.replace('b', (m, p) => m.toUpperCase() + p)", "aB1c"),
    ("[...'a\\u{1F600}b'].length", "3"),
    ("'b'.localeCompare('a') + 'a'.localeCompare('a')", "1"),
  ])
  func strings(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  /// A primitive pattern's symbol methods are never looked up.
  @Test func primitivePatternsHaveNoSymbolMethods() {
    let source = """
      for (const s of [Symbol.match, Symbol.matchAll, Symbol.replace, Symbol.search]) {
        Object.defineProperty(String.prototype, s, { get() { throw s.description } });
      }
      Object.defineProperty(Number.prototype, Symbol.split, { get() { throw 'split' } });
      'ab'.replace('a', 'c') + 'ab'.replaceAll('b', 'd') + 'ab'.search('b') + 'ab'.match('b')
        + [...'ab'.matchAll('a')] + 'a1b'.split(1)
      """
    #expect(evaluate(source) == "cbad1baa,b")
  }
}
