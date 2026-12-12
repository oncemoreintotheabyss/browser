import Testing

/// Tagged templates (ECMA-262 sections 13.2.8.4 and 13.3.11).
@Suite struct TaggedTemplateTests {
  @Test(
    arguments: [
      (
        "function t(s, ...v) { return s.join('|') + ':' + v.join(',') } t`a${1}b${2}c`", "a|b|c:1,2"
      ),
      ("function t(s) { return s.raw[0] } t`\\n`", "\\n"),
      ("function t(s) { return s[0] } t`\\unicode`", "undefined"),
      ("function t(s) { return s.raw[0] } t`\\unicode`", "\\unicode"),
      ("function t(s) { return Object.isFrozen(s) && Object.isFrozen(s.raw) } t``", "true"),
      ("function t(s) { return s } function f() { return t`x` } f() === f()", "true"),
      ("function t(s) { return s } t`x` === t`x`", "false"),
      ("const o = { v: 3, t(s) { return this.v } }; o.t`x`", "3"),
      ("function t(s) { return s.length } t`a${1}b`", "2"),
      ("function t(s) { return Object.keys(s).join() } t`a${1}b`", "0,1"),
      (
        "function t(s) { return Object.getOwnPropertyDescriptor(s, 'raw').enumerable } t``", "false"
      ),
    ] as [(String, String)])
  func taggedTemplates(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
