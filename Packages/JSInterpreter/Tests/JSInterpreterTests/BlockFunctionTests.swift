import Testing

/// Functions declared in a block of sloppy mode code, which are also bound with `var` outside it
/// (ECMA-262 Annex B.3.2).
@Suite struct BlockFunctionTests {
  @Test(arguments: [
    ("{ function f() { return 1 } function f() { return 2 } } f()", "2"),
    (
      "function g() { { function f() { return 1 } function f() { return 2 } } return f() } g()", "2"
    ),
    (
      "switch (1) { case 1: function f() { return 1 } case 2: function f() { return 2 } } f()",
      "2"
    ),
  ])
  func aFunctionDeclaredTwiceInABlockIsCallableAfterIt(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  /// The outer binding gets the block's value each time a declaration is reached, as in
  /// JavaScriptCore.
  @Test func eachDeclarationAssignsTheOuterBinding() {
    let source = """
      var first;
      { function f() { return 1 } first = globalThis.f; f = 5; function f() { return 2 } }
      first() + ' ' + f
      """
    #expect(evaluate(source) == "2 5")
  }
}
