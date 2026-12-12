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

  /// Runs `source` in the main realm, with `other` bound to a second realm's
  /// global object and `F` to a function of that realm whose `prototype`
  /// is not an object.
  private func evaluateWithOtherRealm(_ source: String) -> String {
    var runtime = JSRuntime()
    let realm = runtime.addRealm()
    let function = try? runtime.evaluateScript(
      "function F() {} F.prototype = null; F", realm: realm)
    let global = runtime.globalObject()
    runtime.defineProperty("other", .object(runtime.globalObject(realm: realm)), on: global)
    runtime.defineProperty("F", function ?? .undefined, on: global)
    return evaluate(source, in: &runtime)
  }
}
