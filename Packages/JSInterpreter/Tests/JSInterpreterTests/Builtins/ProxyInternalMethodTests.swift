import JSHeap
import JSInterpreter
import Testing

/// The internal methods of Proxy exotic objects (ECMA-262 section 10.5),
/// with proxies made by `makeProxy(target, handler)` and revoked by
/// `revokeProxy(proxy)`, host functions standing in for the constructor.
@Suite struct ProxyInternalMethodTests {
  @Test(arguments: [
    ("var p = makeProxy({ a: 1 }, {}); p.a + Object.keys(p).length", "2"),
    ("var p = makeProxy({}, { get(t, k, r) { return k + (r === p) } }); p.x", "xtrue"),
    ("var o = Object.create(makeProxy({}, { get(t, k, r) { return r === o } })); o.x", "true"),
    ("'x' in makeProxy({}, { has(t, k) { return k === 'x' } })", "true"),
    ("'y' in Object.create(makeProxy({}, { has() { return true } }))", "true"),
    ("var t = {}; var p = makeProxy(t, {}); p.a = 3; t.a", "3"),
    ("var l = []; makeProxy({}, { set(t, k, v) { l.push(k, v); return 1 } }).b = 4; l + ''", "b,4"),
    ("var t = {}; Reflect.set({}, 'x', 5, makeProxy(t, {})); t.x", "5"),
    ("var p = makeProxy({ a: 1 }, { deleteProperty() { return false } }); delete p.a", "false"),
    ("Reflect.ownKeys(makeProxy({}, { ownKeys() { return ['b', 'a'] } })).join()", "b,a"),
    ("Object.getPrototypeOf(makeProxy({}, { getPrototypeOf() { return Map } })) === Map", "true"),
    ("Object.isExtensible(makeProxy(Object.preventExtensions({}), {}))", "false"),
    ("var t = {}; Object.preventExtensions(makeProxy(t, {})); Object.isExtensible(t)", "false"),
    ("var t = {}; Object.defineProperty(makeProxy(t, {}), 'a', { value: 2 }); t.a", "2"),
    (
      "var h = { getOwnPropertyDescriptor() { return { value: 1, configurable: true } } };"
        + "Object.getOwnPropertyDescriptor(makeProxy({}, h), 'x').writable", "false"
    ),
    ("var ks = []; for (var k in makeProxy({ a: 1, b: 2 }, {})) ks.push(k); ks.join()", "a,b"),
    ("Array.isArray(makeProxy([], {}))", "true"),
    ("Object.prototype.toString.call(makeProxy([], {}))", "[object Array]"),
    ("JSON.stringify(makeProxy({ a: [1] }, {}))", "{\"a\":[1]}"),
    ("with (makeProxy({ x: 7 }, {})) { x }", "7"),
  ])
  func trapsAndForwarding(_ source: String, _ expected: String) {
    #expect(evaluateWithProxies(source) == expected)
  }

  @Test(arguments: [
    "makeProxy(fixed, { get() { return 2 } }).a",
    "'a' in makeProxy(fixed, { has() { return false } })",
    "delete makeProxy(fixed, { deleteProperty() { return true } }).a",
    "Reflect.ownKeys(makeProxy(fixed, { ownKeys() { return [] } }))",
    "Reflect.ownKeys(makeProxy({}, { ownKeys() { return ['a', 'a'] } }))",
    "Reflect.ownKeys(makeProxy({}, { ownKeys() { return [1] } }))",
    "Object.isExtensible(makeProxy({}, { isExtensible() { return false } }))",
    "Object.preventExtensions(makeProxy({}, { preventExtensions() { return true } }))",
    "Object.getPrototypeOf(makeProxy(Object.preventExtensions({}), { getPrototypeOf() { return Array.prototype } }))",
    "Object.getOwnPropertyDescriptor(makeProxy({}, { getOwnPropertyDescriptor() { return { value: 1 } } }), 'x')",
    "Object.defineProperty(makeProxy({}, { defineProperty: () => 1 }), 'x', { configurable: false })",
    "var p = makeProxy({}, {}); revokeProxy(p); p.x",
    "var p = makeProxy([], {}); revokeProxy(p); Array.isArray(p)",
    "makeProxy({}, { get: 1 }).x",
  ])
  func brokenInvariantsAreTypeErrors(_ source: String) {
    let guarded = """
      var fixed = Object.defineProperty({}, 'a', { value: 1 });
      try { \(source); 'no error' } catch (e) { e.constructor.name }
      """
    #expect(evaluateWithProxies(guarded) == "TypeError")
  }

  /// A test thread's stack is small, so the limit here is too.
  @Test func aLongChainOfProxiesIsARangeError() {
    let source = """
      var p = {}; for (var i = 0; i < 100; i++) p = makeProxy(p, {});
      try { p.x } catch (e) { e.constructor.name }
      """
    #expect(evaluateWithProxies(source, maximumNestedRuns: 20) == "RangeError")
  }

  @Test func trapKeysSurviveCollections() {
    let source = """
      var p = makeProxy({}, {
        ownKeys() { return ['k' + 1, 'k' + 2] },
        getOwnPropertyDescriptor(t, k) {
          var junk = [];
          for (var i = 0; i < 1000; i++) junk.push({});
          return { value: k, enumerable: true, configurable: true };
        }
      });
      Object.keys(p).join()
      """
    #expect(evaluateWithProxies(source, policy: .stress) == "k1,k2")
  }
}

/// Runs `source` with `makeProxy` and `revokeProxy` defined.
private func evaluateWithProxies(
  _ source: String,
  policy: CollectionPolicy = .standard,
  maximumNestedRuns: Int = 300
) -> String {
  var runtime = JSRuntime(policy: policy)
  runtime.maximumNestedRuns = maximumNestedRuns
  let global = runtime.globalObject()
  runtime.defineFunction("makeProxy", length: 2, on: global, makeProxy)
  runtime.defineFunction("revokeProxy", length: 1, on: global, revokeProxy)
  return evaluate(source, in: &runtime)
}

private func makeProxy(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
  guard let target = runtime.argument(call, 0).object,
    let handler = runtime.argument(call, 1).object
  else { return .undefined }
  return .object(runtime.heap.makeProxy(target: target, handler: handler, call: nil))
}

private func revokeProxy(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
  if let proxy = runtime.argument(call, 0).object { runtime.heap.revokeProxy(proxy) }
  return .undefined
}
