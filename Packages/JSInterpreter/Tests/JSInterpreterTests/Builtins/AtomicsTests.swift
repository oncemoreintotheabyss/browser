import Testing

/// The Atomics object (ECMA-262 section 25.4), without waiting.
@Suite struct AtomicsTests {
  @Test(arguments: [
    ("var a = new Int32Array(new SharedArrayBuffer(8)); Atomics.add(a, 0, 5) + ',' + a[0]", "0,5"),
    ("var a = new Uint8Array(2); a[1] = 3; Atomics.sub(a, 1, 5) + ',' + a[1]", "3,254"),
    ("var a = new Int16Array([12]); Atomics.and(a, 0, 10) + ',' + Atomics.load(a, 0)", "12,8"),
    ("var a = new Int8Array([1]); Atomics.or(a, 0, 6); Atomics.xor(a, 0, 2); a[0]", "5"),
    ("var a = new Uint32Array([7]); Atomics.exchange(a, 0, 9) + ',' + a[0]", "7,9"),
    (
      "var a = new Int8Array([-1]); Atomics.compareExchange(a, 0, 255, 4) + ','"
        + " + Atomics.compareExchange(a, 0, 4, 2) + ',' + a[0]",
      "-1,4,2"
    ),
    (
      "var a = new BigInt64Array(1); Atomics.store(a, 0, 3n);"
        + " Atomics.add(a, 0, 2n) + ',' + a[0]",
      "3,5"
    ),
    ("1 / Atomics.store(new Int32Array(1), 0, -0)", "Infinity"),
    ("try { Atomics.load(new Float64Array(1), 0) } catch (e) { e instanceof TypeError }", "true"),
    ("try { Atomics.load(new Int32Array(1), 1) } catch (e) { e instanceof RangeError }", "true"),
    ("[1, 2, 3, 4, 8].map((n) => Atomics.isLockFree(n)).join()", "true,true,false,true,true"),
    ("try { Atomics.pause(1.5) } catch (e) { e instanceof TypeError }", "true"),
    ("Object.prototype.toString.call(Atomics)", "[object Atomics]"),
  ])
  func atomics(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
