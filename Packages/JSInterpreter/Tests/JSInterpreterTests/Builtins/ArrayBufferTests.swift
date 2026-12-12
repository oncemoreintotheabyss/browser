import JSInterpreter
import Testing

/// ArrayBuffer objects (ECMA-262 section 25.1).
@Suite struct ArrayBufferTests {
  @Test(arguments: [
    ("new ArrayBuffer(8).byteLength", "8"),
    (
      "var b = new ArrayBuffer(2, { maxByteLength: 4 }); b.resizable + ',' + b.maxByteLength",
      "true,4"
    ),
    ("var b = new ArrayBuffer(2, { maxByteLength: 4 }); b.resize(3); b.byteLength", "3"),
    ("new ArrayBuffer(8).slice(2, -1).byteLength", "5"),
    (
      "var b = new ArrayBuffer(4); var t = b.transfer(6); b.detached + ',' + t.byteLength", "true,6"
    ),
    ("new ArrayBuffer(4, { maxByteLength: 8 }).transferToFixedLength().resizable", "false"),
    ("try { new ArrayBuffer(-1) } catch (e) { e instanceof RangeError }", "true"),
    ("try { ArrayBuffer(1) } catch (e) { e instanceof TypeError }", "true"),
    (
      "ArrayBuffer.isView({}) + Object.prototype.toString.call(new ArrayBuffer(0))",
      "false[object ArrayBuffer]"
    ),
  ])
  func arrayBuffers(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
