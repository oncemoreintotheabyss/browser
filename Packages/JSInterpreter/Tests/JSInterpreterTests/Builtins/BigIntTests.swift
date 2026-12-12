import Testing

/// BigInt values (ECMA-262 sections 6.1.6.2 and 21.2).
@Suite struct BigIntTests {
  @Test(arguments: [
    ("1_000n", "1000n"),
    ("0x1F_ffn", "8191n"),
    ("0B101n", "5n"),
    ("0o17n", "15n"),
    ("123456789012345678901234567890n", "123456789012345678901234567890n"),
    ("typeof 0n", "bigint"),
    ("1n === 0x1n", "true"),
    ("1n === 2n", "false"),
    ("1n === 1", "false"),
    ("[1n, 2n]", "[1n, 2n]"),
    ("`${10n}`", "10"),
    ("try { +1n } catch (e) { e instanceof TypeError }", "true"),
    ("+'2'", "2"),
  ])
  func literals(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
