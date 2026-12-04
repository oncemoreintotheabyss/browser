import Testing

/// Operators and literals (ECMA-262 section 13).
@Suite struct ExpressionTests {
  @Test(arguments: [
    ("1 + 2 * 3", "7"),
    ("(1 + 2) * 3", "9"),
    ("7 % 3", "1"),
    ("2 ** 10", "1024"),
    ("1 / 0", "Infinity"),
    ("-0 === 0", "true"),
    ("'a' + 1", "a1"),
    ("'5' * '2'", "10"),
    ("1 < 2 && 2 < 3", "true"),
    ("null ?? 'default'", "default"),
    ("0 || 'fallback'", "fallback"),
    ("typeof undefined", "undefined"),
    ("typeof notDeclared", "undefined"),
    ("typeof function () {}", "function"),
    ("~5", "-6"),
    ("-1 >>> 28", "15"),
    ("1 << 31", "-2147483648"),
    ("null == undefined", "true"),
    ("'1' == 1", "true"),
    ("NaN === NaN", "false"),
    ("'b' > 'a'", "true"),
    ("[1, 2, 3].length", "3"),
    ("({ a: 1, b: 'two' })", "{ a: 1, b: 'two' }"),
    ("`one ${1 + 1} three`", "one 2 three"),
    ("void 0", "undefined"),
    ("1, 2, 3", "3"),
    ("true ? 'yes' : 'no'", "yes"),
    ("'x' in { x: 1 }", "true"),
    ("[] instanceof Array", "true"),
    ("delete ({ a: 1 }).a", "true"),
    ("({ a: { b: null } }).a?.b?.c", "undefined"),
    ("[...[1, 2], 3]", "[1, 2, 3]"),
    ("({ ...{ a: 1 }, b: 2 })", "{ a: 1, b: 2 }"),
  ])
  func evaluates(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
