import JSHeap
import JSInterpreter
import Testing

/// GetFunctionRealm (ECMA-262 section 7.3.24): a constructor's default
/// prototype comes from the realm of the constructor, not the running code.
@Suite struct FunctionRealmTests {
  @Test(arguments: [
    (
      "Object.getPrototypeOf(Reflect.construct(Array, [], F)) === other.Array.prototype",
      "true"
    ),
    (
      "Object.getPrototypeOf(Reflect.construct(Date, [], F.bind())) === other.Date.prototype",
      "true"
    ),
    (
      "Object.getPrototypeOf(Reflect.construct(function () {}, [], F)) === other.Object.prototype",
      "true"
    ),
    (
      "Object.getPrototypeOf(Reflect.construct(Error, [], F)) === other.Error.prototype",
      "true"
    ),
  ])
  func defaultPrototype(_ source: String, _ expected: String) {
    #expect(evaluateWithOtherRealm(source) == expected)
  }

  @Test(arguments: [
    (
      "var a = []; a.constructor = other.Array; "
        + "Object.getPrototypeOf(a.map(x => x)) === Array.prototype",
      "true"
    ),
    (
      "other.Array.prototype.constructor = null; var a = []; a.constructor = other.Array; "
        + "Object.getPrototypeOf(a.map(x => x)) === Array.prototype",
      "true"
    ),
  ])
  func arraySpecies(_ source: String, _ expected: String) {
    #expect(evaluateWithOtherRealm(source) == expected)
  }
}
