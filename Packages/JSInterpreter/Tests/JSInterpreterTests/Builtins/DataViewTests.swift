import JSInterpreter
import Testing

/// DataView objects (ECMA-262 section 25.3).
@Suite struct DataViewTests {
  @Test(arguments: [
    ("var v = new DataView(new ArrayBuffer(8), 2); v.byteOffset + ',' + v.byteLength", "2,6"),
    (
      "var v = new DataView(new ArrayBuffer(4)); v.setInt16(0, -2); v.getUint8(0) + ',' + v.getUint8(1)",
      "255,254"
    ),
    ("var v = new DataView(new ArrayBuffer(4)); v.setUint16(0, 258, true); v.getUint8(0)", "2"),
    ("var v = new DataView(new ArrayBuffer(8)); v.setFloat64(0, 1.5); v.getFloat64(0)", "1.5"),
    ("var v = new DataView(new ArrayBuffer(4)); v.setFloat16(0, 0.5); v.getFloat16(0)", "0.5"),
    (
      "try { new DataView(new ArrayBuffer(2)).getInt32(0) } catch (e) { e instanceof RangeError }",
      "true"
    ),
    (
      "var b = new ArrayBuffer(2, { maxByteLength: 8 }); var v = new DataView(b); b.resize(6); v.byteLength",
      "6"
    ),
    ("ArrayBuffer.isView(new DataView(new ArrayBuffer(1)))", "true"),
    ("Object.prototype.toString.call(new DataView(new ArrayBuffer(1)))", "[object DataView]"),
  ])
  func dataViews(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
