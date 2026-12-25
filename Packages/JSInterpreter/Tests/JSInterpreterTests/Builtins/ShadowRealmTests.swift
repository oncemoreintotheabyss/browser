import Testing

/// ShadowRealm: code run in a realm of its own, exchanging only primitives
/// and wrapped functions.
@Suite struct ShadowRealmTests {
  @Test(arguments: [
    ("new ShadowRealm().evaluate('1 + 1')", "2"),
    ("new ShadowRealm().evaluate('globalThis') ", "TypeError"),
    ("typeof new ShadowRealm().evaluate('x => x * 2')", "function"),
    ("new ShadowRealm().evaluate('x => x * 2')(21)", "42"),
    ("new ShadowRealm().evaluate('Array') === Array", "false"),
    (
      "new ShadowRealm().evaluate("
        + "'Object.getOwnPropertyNames(globalThis).filter(name => "
        + "!Object.getOwnPropertyDescriptor(globalThis, name).configurable).join()')",
      "NaN,Infinity,undefined"
    ),
    (
      "(realm => realm.evaluate('const a = 1; a') + realm.evaluate('const a = 2; a'))"
        + "(new ShadowRealm())",
      "3"
    ),
    ("(realm => realm.evaluate('var b = 4') ?? realm.evaluate('b'))(new ShadowRealm())", "4"),
  ])
  func shadowRealm(_ source: String, _ expected: String) {
    let result = evaluate("try { String(\(source)) } catch (error) { error.name }")
    #expect(result == expected)
  }
}
