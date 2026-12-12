import Testing

/// SharedArrayBuffer objects (ECMA-262 section 25.2).
@Suite struct SharedArrayBufferTests {
  @Test(arguments: [
    ("new SharedArrayBuffer(8).byteLength", "8"),
    ("Object.prototype.toString.call(new SharedArrayBuffer(1))", "[object SharedArrayBuffer]"),
    ("var b = new SharedArrayBuffer(2, { maxByteLength: 4 }); b.grow(4); b.byteLength", "4"),
    (
      "var b = new SharedArrayBuffer(2, { maxByteLength: 4 });"
        + " try { b.grow(1) } catch (e) { e instanceof RangeError }",
      "true"
    ),
    ("new SharedArrayBuffer(1).growable + ' ' + new SharedArrayBuffer(3).maxByteLength", "false 3"),
    ("var a = new Uint8Array(new SharedArrayBuffer(4)); a.set([1, 2, 3]); a.join()", "1,2,3,0"),
    (
      "var b = new SharedArrayBuffer(4); new Uint8Array(b).set([1, 2, 3, 4]);"
        + " new Uint8Array(b.slice(1, 3)).join()",
      "2,3"
    ),
    (
      "try { ArrayBuffer.prototype.slice.call(new SharedArrayBuffer(1)) }"
        + " catch (e) { e instanceof TypeError }",
      "true"
    ),
    ("new DataView(new SharedArrayBuffer(2)).getInt16(0)", "0"),
  ])
  func sharedArrayBuffers(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
