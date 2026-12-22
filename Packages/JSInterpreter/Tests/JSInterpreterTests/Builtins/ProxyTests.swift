import Testing

/// The Proxy constructor, Proxy.revocable, and a proxy's [[Call]] and
/// [[Construct]] (ECMA-262 sections 28.2, 10.5.12, and 10.5.13).
@Suite struct ProxyTests {
  @Test(arguments: [
    ("new Proxy({ a: 1 }, {}).a", "1"),
    ("typeof Proxy + Proxy.length + Proxy.name + ('prototype' in Proxy)", "function2Proxyfalse"),
    ("try { Proxy({}, {}) } catch (e) { e instanceof TypeError }", "true"),
    ("try { new Proxy(1, {}) } catch (e) { e instanceof TypeError }", "true"),
    ("try { new Proxy({}, null) } catch (e) { e instanceof TypeError }", "true"),
    ("typeof new Proxy(function () {}, {}) + typeof new Proxy({}, {})", "functionobject"),
    ("new Proxy(function (a) { return a * 2 }, {})(4)", "8"),
    ("new Proxy(() => 1, { apply(t, self, args) { return args.length + self } }).call(5, 1)", "6"),
    ("new (new Proxy(function () { this.x = 3 }, {}))().x", "3"),
    // Flat, not one nested expression: on a test thread's stack in a debug
    // build, the parser's stack guard trips on nesting this deep (#1254).
    (
      "var h = { construct(t, a) { return { n: a[0] } } };"
        + "var P = new Proxy(function () {}, h); new P(9).n", "9"
    ),
    ("try { new (new Proxy(() => 1, {}))() } catch (e) { e instanceof TypeError }", "true"),
    (
      "var P = new Proxy(function () {}, { construct: () => 1 });"
        + "try { new P() } catch (e) { e.name }", "TypeError"
    ),
    (
      "var r = Proxy.revocable({}, {}); r.revoke(); r.revoke();"
        + "try { r.proxy.a } catch (e) { e.name }", "TypeError"
    ),
    ("var r = Proxy.revocable(function () {}, {}); r.revoke(); typeof r.proxy", "function"),
    ("Object.keys(Proxy.revocable({}, {})).join()", "proxy,revoke"),
    ("Proxy.revocable({}, {}).revoke.length + Proxy.revocable({}, {}).revoke.name", "0"),
  ])
  func proxy(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test func aProxyOfAnotherRealmsConstructorMakesObjectsOfThatRealm() {
    let source = """
      var C = new Proxy(F, {});
      Object.getPrototypeOf(Reflect.construct(Array, [], C)) === other.Array.prototype
      """
    #expect(evaluateWithOtherRealm(source) == "true")
  }

  @Test func aRevokedProxyHasNoRealm() {
    let source = """
      var r = Proxy.revocable(function () {}, {}); r.revoke();
      try { Reflect.construct(Array, [], r.proxy) } catch (e) { e.name }
      """
    #expect(evaluate(source) == "TypeError")
  }
}
