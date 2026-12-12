import Testing

/// Uint8Array to and from base64 and hex (ECMA-262 section 23.3).
@Suite struct Uint8ArrayEncodingTests {
  @Test(arguments: [
    ("Uint8Array.fromBase64('ZXhhZg').join()", "101,120,97,102"),
    (
      "Uint8Array.fromBase64('ZXhhZg', { lastChunkHandling: 'stop-before-partial' }).join()",
      "101,120,97"
    ),
    ("Uint8Array.fromBase64(' Zm9v _w', { alphabet: 'base64url' }).join()", "102,111,111,255"),
    (
      "try { Uint8Array.fromBase64('ZXhhZg=') } catch (error) { error.constructor.name }",
      "SyntaxError"
    ),
    (
      "new Uint8Array([255, 254, 1]).toBase64({ alphabet: 'base64url', omitPadding: true })", "__4B"
    ),
    ("new Uint8Array([102, 111]).toBase64()", "Zm8="),
  ])
  func base64(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("Uint8Array.fromHex('0aFf').join()", "10,255"),
    ("new Uint8Array([10, 255]).toHex()", "0aff"),
    ("try { Uint8Array.fromHex('abc') } catch (error) { error.constructor.name }", "SyntaxError"),
  ])
  func hex(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    (
      "var t = new Uint8Array(4); var r = t.setFromHex('0102030405'); [r.read, r.written, t.join()].join(' ')",
      "8 4 1,2,3,4"
    ),
    (
      "var t = new Uint8Array(2); var r = t.setFromBase64('Zm9v'); [r.read, r.written, t.join()].join(' ')",
      "0 0 0,0"
    ),
    (
      "var t = new Uint8Array(5).fill(9); try { t.setFromBase64('MjYyZm.9v') } catch (e) {} t.join()",
      "50,54,50,9,9"
    ),
  ])
  func setFrom(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
