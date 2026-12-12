import JSInterpreter
import Testing

/// BigInt64Array, BigUint64Array (ECMA-262 section 23.2), and DataView's
/// BigInt methods (25.3.4).
@Suite struct BigIntTypedArrayTests {
  @Test(arguments: [
    ("var a = new BigInt64Array(2); a[0] = -1n; a[0]", "-1n"),
    ("var a = new BigUint64Array(1); a[0] = -1n; a[0]", "18446744073709551615n"),
    ("var a = new BigInt64Array(1); a[0] = 2n ** 63n; a[0]", "-9223372036854775808n"),
    ("BigInt64Array.BYTES_PER_ELEMENT", "8"),
    ("new BigInt64Array([1n, 2n, 3n]).join()", "1,2,3"),
    ("new BigInt64Array(['5', true])[0] + new BigInt64Array(['5', true])[1]", "6n"),
    ("new BigInt64Array([3n, -1n, 2n]).sort().join()", "-1,2,3"),
    ("new BigUint64Array([3n, 1n]).toSorted((a, b) => Number(b - a)).join()", "3,1"),
    ("new BigInt64Array([1n, 2n]).reverse().join()", "2,1"),
    ("new BigInt64Array(3).fill(7n).join()", "7,7,7"),
    ("new BigInt64Array([1n, 2n]).with(0, 9n).join()", "9,2"),
    ("new BigInt64Array([1n, 2n, 3n]).slice(1).join()", "2,3"),
    ("new BigInt64Array([1n, 2n]).map(x => x * 2n).join()", "2,4"),
    ("new BigInt64Array([1n, 2n]).includes(2n)", "true"),
    ("new BigUint64Array(new BigInt64Array([-1n]))[0]", "18446744073709551615n"),
    ("var a = new BigInt64Array(2); a.set([4n, 5n]); a.join()", "4,5"),
  ])
  func bigIntTypedArrays(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    "new BigInt64Array(1)[0] = 1",
    "new BigInt64Array([1])",
    "new BigInt64Array(1).fill(1)",
    "new BigInt64Array(new Int8Array(1))",
    "new Int8Array(new BigInt64Array(1))",
    "new BigInt64Array(1).set(new Int8Array(1))",
    "new Float64Array(1)[0] = 1n",
  ])
  func mixingContentTypesIsATypeError(_ source: String) {
    let guarded = "try { \(source); 'no error' } catch (e) { e.constructor.name }"
    #expect(evaluate(guarded) == "TypeError")
  }

  @Test(arguments: [
    ("v.setBigInt64(0, -2n); v.getBigInt64(0)", "-2n"),
    ("v.setBigInt64(0, -1n); v.getBigUint64(0)", "18446744073709551615n"),
    ("v.setBigUint64(0, 258n, true); v.getUint8(0)", "2"),
    ("v.setBigUint64(0, 1n); v.getUint8(7)", "1"),
    ("try { v.setBigInt64(0, 1) } catch (e) { e.constructor.name }", "TypeError"),
  ])
  func dataViewBigIntMethods(_ source: String, _ expected: String) {
    #expect(evaluate("var v = new DataView(new ArrayBuffer(8)); " + source) == expected)
  }
}
