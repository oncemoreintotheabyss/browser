import JSInterpreter
import Testing

/// The immutable ArrayBuffer proposal: `transferToImmutable`,
/// `sliceToImmutable`, `immutable`, and the views that cannot write.
@Suite struct ImmutableArrayBufferTests {
  @Test(arguments: [
    (
      "var b = new ArrayBuffer(2); var t = b.transferToImmutable(); b.detached + ',' + t.immutable",
      "true,true"
    ),
    ("new Uint8Array([1, 2, 3]).buffer.sliceToImmutable(1).byteLength", "2"),
    ("new ArrayBuffer(1).immutable", "false"),
    (
      "var a = new Uint8Array(new Uint8Array([7]).buffer.transferToImmutable()); a[0] = 9; a[0]",
      "7"
    ),
    (
      "var a = new Uint8Array(new ArrayBuffer(1).transferToImmutable()); "
        + "try { a.fill(1) } catch (e) { e instanceof TypeError }", "true"
    ),
    (
      "var v = new DataView(new ArrayBuffer(1).transferToImmutable()); "
        + "try { v.setInt8(0, 1) } catch (e) { e instanceof TypeError }", "true"
    ),
    (
      "var b = new ArrayBuffer(1).transferToImmutable(); "
        + "try { b.transfer() } catch (e) { e instanceof TypeError }", "true"
    ),
  ])
  func immutableBuffers(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
