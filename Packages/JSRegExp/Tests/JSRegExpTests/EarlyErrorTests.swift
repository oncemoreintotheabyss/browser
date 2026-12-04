import Testing

@testable import JSRegExp

/// Patterns and flags, as in a regular expression literal `/pattern/flags`.
struct Literal: CustomTestStringConvertible, Sendable {
  let pattern: String
  let flags: String

  init(_ pattern: String, _ flags: String = "") {
    self.pattern = pattern
    self.flags = flags
  }

  var testDescription: String { "/\(pattern)/\(flags)" }
}

@Suite struct EarlyErrorTests {
  @Test(arguments: [
    // Annex B.1.2 accepts these without u or v.
    Literal("]"), Literal("{"), Literal("}"), Literal("a{"), Literal("a{1"), Literal("a{,5}"),
    Literal("\\a"), Literal("\\c"), Literal("\\c1"), Literal("\\8"), Literal("\\1"),
    Literal("\\00"), Literal("\\x"), Literal("\\u{1}"), Literal("\\k"), Literal("\\k<a"),
    Literal("[\\d-a]"), Literal("[a-\\d]"), Literal("(?=a)*"), Literal("(?!a){2}"),
    Literal("\\p{Lu}"), Literal("[\\k]"), Literal("\\-"),
    // Every mode.
    Literal("a{2,2}"), Literal("(?<a>.)\\k<a>"), Literal("(?<a>.)|(?<a>.)"),
    Literal("(?:(?<a>x)|(?<a>y))\\k<a>"), Literal("(?<$𐒤>a)"), Literal("(?<\\u{41}>a)"),
    Literal("(?<\\uD835\\uDC9C>a)"), Literal("(?<a\\u200Cb>c)"), Literal("(?i:a)"),
    Literal("(?-i:a)"), Literal("(?ims-:a)"), Literal("(?m-is:a)"), Literal("[\\]]"),
    Literal("\\u{10FFFF}", "u"), Literal("\\p{Script_Extensions=Latin}", "u"),
    Literal("\\p{Any}", "u"), Literal("[\\p{L}--\\p{Lu}]", "v"), Literal("[[a-z]&&[aeiou]]", "v"),
    Literal("[\\q{}]", "v"), Literal("[^\\q{a}]", "v"), Literal("\\p{Basic_Emoji}", "v"),
    Literal("[^[\\p{L}]]", "v"), Literal("[a-c\\q{bc}[x]]", "v"), Literal("[^[^\\p{L}]]", "v"),
    Literal("[!#%]", "v"), Literal("\\/", "u"), Literal("[\\-]", "u"),
  ])
  func accepts(_ literal: Literal) {
    #expect(throws: Never.self) { try parse(literal.pattern, literal.flags) }
  }

  @Test(arguments: [
    // Quantifiers.
    Literal("*"), Literal("a**"), Literal("+a"), Literal("{1}"), Literal("a{2,1}"),
    Literal("^*"), Literal("(?<=a)*"), Literal("(?=a)*", "u"), Literal("a{1}{2}"),
    Literal("{", "u"), Literal("}", "u"), Literal("]", "u"), Literal("a{", "u"),
    // Groups.
    Literal("("), Literal(")"), Literal("(?"), Literal("(?a)"), Literal("(?<>a)"),
    Literal("(?<1a>b)"), Literal("(?<a-b>c)"), Literal("(?<a>b)(?<a>c)"),
    Literal("(?<a>(?<a>b))"), Literal("(?<a>b)|(?<a>c)(?<a>d)"), Literal("(?<a"),
    Literal("(?<a>b)\\k<b>"), Literal("(?<a>b)\\k"), Literal("\\k<a>", "u"), Literal("\\k", "u"),
    // Modifiers.
    Literal("(?ii:a)"), Literal("(?-:a)"), Literal("(?i-i:a)"), Literal("(?I:a)"),
    Literal("(?g:a)"), Literal("(?i)"), Literal("(?i-m-s:a)"), Literal("(?\\u0069:a)"),
    // Escapes with u.
    Literal("\\a", "u"), Literal("\\c", "u"), Literal("\\c1", "u"), Literal("\\00", "u"),
    Literal("\\1", "u"), Literal("\\x1", "u"), Literal("\\u12", "u"), Literal("\\u{110000}", "u"),
    Literal("\\-", "u"), Literal("[\\1]", "u"), Literal("[\\c1]", "u"), Literal("\\"),
    // Classes.
    Literal("["), Literal("[b-a]"), Literal("[\\d-a]", "u"), Literal("[a-\\w]", "u"),
    Literal("[z-\\x00]", "u"),
    // Property escapes.
    Literal("\\p{lu}", "u"), Literal("\\p{IsLu}", "u"), Literal("\\p{ASCII=Y}", "u"),
    Literal("\\p{Script}", "u"), Literal("\\p{Script=latin}", "u"), Literal("\\p", "u"),
    Literal("\\p{Lu", "u"), Literal("\\p{Basic_Emoji}", "u"), Literal("\\P{Basic_Emoji}", "v"),
    Literal("\\p{Block=Basic_Latin}", "u"), Literal("\\p{ Lu}", "u"),
    // Class sets.
    Literal("[a-z&&b]", "v"), Literal("[a&&b--c]", "v"), Literal("[a&&&b]", "v"),
    Literal("[a--]", "v"), Literal("[(]", "v"), Literal("[a!!b]", "v"), Literal("[-a]", "v"),
    Literal("[^\\q{ab}]", "v"), Literal("[^\\p{RGI_Emoji}]", "v"), Literal("[^[\\q{ab}]]", "v"),
    Literal("[a&&b&&c--d]", "v"), Literal("[\\q{a]", "v"), Literal("[z-a]", "v"),
    Literal("[&&a]", "v"), Literal("[a&&]", "v"),
  ])
  func rejects(_ literal: Literal) {
    #expect(throws: JSRegExpSyntaxError.self) { try parse(literal.pattern, literal.flags) }
  }
}
