import Testing

/// A built-in function runs in its own realm (ECMA-262 section 10.3.1):
/// the intrinsics it reaches for are its realm's, not its caller's.
@Suite struct BuiltinRealmTests {
  @Test(arguments: [
    ("Object.getPrototypeOf(other.Object(1)) === other.Number.prototype", "true"),
    ("new other.Function('return Array')() === other.Array", "true"),
    (
      "Object.getPrototypeOf(other.Array.prototype.map.call([1], x => x)) "
        + "=== other.Array.prototype",
      "true"
    ),
    ("try { other.Object.defineProperty(1) } catch (e) { e instanceof other.TypeError }", "true"),
    ("Object.getPrototypeOf(Object(1)) === Number.prototype", "true"),
  ])
  func builtinRealm(_ source: String, _ expected: String) {
    #expect(evaluateWithOtherRealm(source) == expected)
  }
}
