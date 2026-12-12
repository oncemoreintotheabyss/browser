import JSInterpreter
import Testing

/// TypedArray objects (ECMA-262 section 23.2).
@Suite struct TypedArrayTests {
  @Test(arguments: [
    ("var a = new Uint8Array([1, 2, 300]); a.join()", "1,2,44"),
    ("var a = new Int16Array(2); a[0] = 40000; a[1] = '7'; a.join()", "-25536,7"),
    ("new Uint8ClampedArray([300, -5, 2.5]).join()", "255,0,2"),
    ("new Float32Array([1.1])[0] === Math.fround(1.1)", "true"),
    (
      "var a = new Uint8Array(2); a['1.5'] = 9; a[-0] = 1; a['-0'] = 2; a.join() + a['1.5']",
      "1,0undefined"
    ),
    (
      "var b = new ArrayBuffer(8); new Uint16Array(b, 2, 2).length + new Uint32Array(b).length", "4"
    ),
    ("var a = new Uint8Array([3, 1, 2]); a.sort().join() + a.subarray(1).join()", "1,2,32,3"),
    ("Uint8Array.from([1, 2], (x) => x * 2).join() + Int8Array.of(-1).join()", "2,4-1"),
    (
      "var a = new Float64Array([1, NaN, -0, 0]); a.sort(); Object.is(a[0], -0) && isNaN(a[3])",
      "true"
    ),
    ("var a = new Uint8Array([1, 2, 3, 4, 5]); a.copyWithin(0, 3).join()", "4,5,3,4,5"),
    (
      "var a = new Uint8Array(4); a.set([1, 2], 2); a.set(new Uint8Array([9]), 0); a.join()",
      "9,0,1,2"
    ),
    ("new Uint8Array([1, 2, 3]).map((x) => x * 2).filter((x) => x > 2).join()", "4,6"),
    ("[...new Uint8Array([5, 6]).entries()].join('|')", "0,5|1,6"),
    ("var a = new Uint8Array(2); a.buffer.transfer(); a.length + ',' + a[0]", "0,undefined"),
    (
      "try { new Uint8Array(new ArrayBuffer(4), 1, 4) } catch (e) { e instanceof RangeError }",
      "true"
    ),
    ("Object.getPrototypeOf(Int8Array) === Object.getPrototypeOf(Uint8Array)", "true"),
    (
      "Object.prototype.toString.call(new Float16Array(1)) + Float16Array.BYTES_PER_ELEMENT",
      "[object Float16Array]2"
    ),
    (
      "new Uint8Array([1, 2]).with(-1, 7).join() + new Uint8Array([1, 2]).toReversed().join()",
      "1,72,1"
    ),
  ])
  func typedArrays(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
