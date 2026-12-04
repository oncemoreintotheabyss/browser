import Testing

/// Boolean, Number, Symbol, and String objects: wrappers with their
/// primitive in an internal slot (ECMA-262 sections 20.3, 21.1, 20.4, 22.1).
@Suite struct PrimitiveWrapperTests {
  @Test(arguments: [
    ("typeof new Boolean(false)", "object"),
    ("new Boolean(0).valueOf()", "false"),
    ("Object.prototype.toString.call(new Boolean(true))", "[object Boolean]"),
    ("Boolean.prototype.valueOf()", "false"),
    ("try { Boolean.prototype.toString.call({}) } catch (e) { e instanceof TypeError }", "true"),
    ("new Number(5) + 1", "6"),
    ("Object.prototype.toString.call(Object(1))", "[object Number]"),
    ("Number.prototype.valueOf()", "0"),
    ("Object(Symbol.iterator).valueOf() === Symbol.iterator", "true"),
    ("new String('ab').length", "2"),
    ("Object.getOwnPropertyNames(new String('ab')).join()", "0,1,length"),
    ("Object.getOwnPropertyDescriptor(new String('ab'), '0').writable", "false"),
    ("Object.getOwnPropertyNames(new Boolean(true)).length", "0"),
    ("var x = [0, 1]; x.length = new Number(1); x.length", "1"),
  ])
  func wrappers(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
