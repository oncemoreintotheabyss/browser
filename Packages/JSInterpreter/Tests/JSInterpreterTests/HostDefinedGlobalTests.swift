import JSHeap
import Testing

@testable import JSInterpreter

/// A realm whose global object and global `this` the host defines, as
/// InitializeHostDefinedRealm lets it: a Window whose prototype chain the
/// host made, and a WindowProxy as the `this` of its scripts.
///
/// ECMA-262 section 9.6: <https://tc39.es/ecma262/#sec-initializehostdefinedrealm>
@Suite struct HostDefinedGlobalTests {
  /// A runtime whose main realm's global inherits `greet()` and `kind`
  /// from a prototype the host made, as a Window inherits EventTarget's
  /// methods.
  func runtimeWithGlobalPrototype() -> JSRuntime {
    var runtime = JSRuntime()
    let prototype = runtime.makePlainObject()
    runtime.defineProperty("kind", .string(runtime.heap.makeString("window")), on: prototype)
    runtime.defineFunction("greet", length: 0, on: prototype) { runtime, call in
      .boolean(call.this == .object(runtime.globalObject()))
    }
    runtime.setGlobalPrototype(prototype)
    return runtime
  }

  @Test func bareNamesFindTheGlobalsPrototype() {
    var runtime = runtimeWithGlobalPrototype()
    #expect(evaluate("kind", in: &runtime) == "window")
    #expect(evaluate("typeof greet", in: &runtime) == "function")
    #expect(evaluate("globalThis.greet()", in: &runtime) == "true")
    let assigned = "kind = 'own'; [kind, Object.getPrototypeOf(globalThis).kind]"
    #expect(evaluate(assigned, in: &runtime) == "['own', 'window']")
  }

  @Test func theGlobalsOwnBuiltinsStay() {
    var runtime = runtimeWithGlobalPrototype()
    let chain = "Object.getPrototypeOf(Object.getPrototypeOf(globalThis)) === Object.prototype"
    #expect(evaluate(chain, in: &runtime) == "true")
    #expect(evaluate("Array.isArray([])", in: &runtime) == "true")
  }

  @Test func theGlobalThisValueIsTheHosts() {
    var runtime = JSRuntime()
    let proxy = runtime.makePlainObject()
    runtime.defineProperty("isProxy", .boolean(true), on: proxy)
    runtime.setGlobalThisValue(proxy)
    #expect(evaluate("this.isProxy", in: &runtime) == "true")
    #expect(evaluate("globalThis.isProxy", in: &runtime) == "true")
    #expect(evaluate("(function () { return this.isProxy })()", in: &runtime) == "true")
    #expect(evaluate("(() => this.isProxy)()", in: &runtime) == "true")
    #expect(evaluate("(0, eval)('this.isProxy')", in: &runtime) == "true")
    #expect(evaluate("(function () { 'use strict'; return this })()", in: &runtime) == "undefined")
  }

  @Test func anotherRealmKeepsItsOwnGlobalThisValue() {
    var runtime = JSRuntime()
    let realm = runtime.addRealm()
    let proxy = runtime.makePlainObject(realm: realm)
    runtime.setGlobalThisValue(proxy, realm: realm)
    let other = try? runtime.evaluateScript("this === globalThis", realm: realm)
    #expect(other == .boolean(true))
    #expect(evaluate("this === globalThis", in: &runtime) == "true")
    let main = try? runtime.evaluateScript("this", realm: 0)
    #expect(main == .object(runtime.globalObject()))
  }
}
