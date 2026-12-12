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

  @Test(arguments: [
    ("2n ** 64n + 1n", "18446744073709551617n"),
    ("10n - 20n", "-10n"),
    ("-7n / 2n", "-3n"),
    ("-7n % 2n", "-1n"),
    ("6n * -7n", "-42n"),
    ("-1n >> 10n", "-1n"),
    ("1n << 3n", "8n"),
    ("5n & -2n", "4n"),
    ("5n | -8n", "-3n"),
    ("5n ^ 3n", "6n"),
    ("~5n", "-6n"),
    ("-(5n)", "-5n"),
    ("let x = 1n; x++; x", "2n"),
    ("let y = 1n; y--", "1n"),
    ("'a' + 1n", "a1"),
    ("({ valueOf() { return 2n } }) * 3n", "6n"),
    ("Number(2n ** 64n)", "18446744073709552000"),
  ])
  func arithmetic(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("try { 1n + 1 } catch (e) { e.constructor.name }", "TypeError"),
    ("try { 1n >>> 1n } catch (e) { e.constructor.name }", "TypeError"),
    ("try { 1n / 0n } catch (e) { e.constructor.name }", "RangeError"),
    ("try { 2n ** -1n } catch (e) { e.constructor.name }", "RangeError"),
    ("try { Math.abs(1n) } catch (e) { e.constructor.name }", "TypeError"),
  ])
  func errors(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("1n < 2", "true"),
    ("2 < 1n", "false"),
    ("1n < 1.5", "true"),
    ("1n < NaN", "false"),
    ("1n < '2'", "true"),
    ("'x' < 1n", "false"),
    ("1n >= 1n", "true"),
    ("1n == 1", "true"),
    ("1n == '1'", "true"),
    ("1n == 'x'", "false"),
    ("0n == false", "true"),
    ("1n == Infinity", "false"),
    ("1n != 1.5", "true"),
    ("!!0n", "false"),
    ("0n ? 'yes' : 'no'", "no"),
  ])
  func comparisons(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("BigInt(42)", "42n"),
    ("BigInt(' 0x1f ')", "31n"),
    ("BigInt(true)", "1n"),
    ("BigInt(Number.MAX_SAFE_INTEGER) + 2n", "9007199254740993n"),
    ("try { BigInt(1.5) } catch (e) { e.constructor.name }", "RangeError"),
    ("try { BigInt('1.5') } catch (e) { e.constructor.name }", "SyntaxError"),
    ("try { BigInt(undefined) } catch (e) { e.constructor.name }", "TypeError"),
    ("try { new BigInt(1) } catch (e) { e.constructor.name }", "TypeError"),
    ("BigInt.asIntN(8, 255n)", "-1n"),
    ("BigInt.asUintN(64, -1n)", "18446744073709551615n"),
    ("(255n).toString(16)", "ff"),
    ("(-255n).toString(2)", "-11111111"),
    ("Object(1n).valueOf() === 1n", "true"),
    ("typeof Object(1n)", "object"),
    ("Object.prototype.toString.call(1n)", "[object BigInt]"),
    ("try { JSON.stringify(1n) } catch (e) { e.constructor.name }", "TypeError"),
    (
      "BigInt.prototype.toJSON = function () { return this.toString() }; JSON.stringify([1n])",
      "[\"1\"]"
    ),
    ("new Map([[1n, 'a']]).get(1n)", "a"),
    ("new Set([1n, 1n, 2n]).size", "2"),
    ("[1n, 2n].includes(2n)", "true"),
  ])
  func builtins(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
