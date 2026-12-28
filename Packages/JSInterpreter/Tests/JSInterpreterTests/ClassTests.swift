import Testing

/// Classes (ECMA-262 section 15.7) and `super` (13.3.7).
@Suite struct ClassTests {
  @Test(arguments: [
    (
      "class A { constructor(x) { this.x = x } get double() { return this.x * 2 } } new A(4).double",
      "8"
    ),
    ("class A { static make() { return new A() } } A.make() instanceof A", "true"),
    ("class A {} typeof A", "function"),
    ("class A {} A()", "Uncaught TypeError: A class constructor cannot be called without new"),
    ("class A { m() {} } Object.keys(A.prototype).length", "0"),
    ("class A { x = 1; y = this.x + 1 } const a = new A(); a.x + a.y", "3"),
    ("class A { static count = 2; static { A.count *= 10 } } A.count", "20"),
    ("class A { ['comp' + 'uted']() { return 7 } } new A().computed()", "7"),
    ("const C = class {}; C.name", "C"),
    ("class A { constructor(a, b) {} } A.length", "2"),
    ("class A { x = 1 } Object.getOwnPropertySymbols(A).length", "0"),
  ])
  func classes(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    (
      "class A { constructor() { this.a = 1 } } class B extends A { constructor() { super(); this.b = 2 } } "
        + "const b = new B(); b.a + b.b", "3"
    ),
    (
      "class A { hi() { return 'A' } } class B extends A { hi() { return super.hi() + 'B' } } new B().hi()",
      "AB"
    ),
    ("class A { constructor(v) { this.v = v } } class B extends A {} new B(5).v", "5"),
    (
      "class B extends Object { constructor() { this.x = 1 } } new B()",
      "Uncaught ReferenceError: Cannot access 'this' before initialization"
    ),
    ("class A { f = 'field' } class B extends A { g = this.f + '!' } new B().g", "field!"),
    ("class A {} class B extends A {} Object.getPrototypeOf(B) === A", "true"),
    ("class A extends null {} Object.getPrototypeOf(A.prototype)", "null"),
    ("const o = { greet() { return 'hi ' + super.toString() } }; o.greet()", "hi [object Object]"),
    (
      "class A { static who() { return 'A' } } class B extends A { static who() { return super.who() + 'B' } } B.who()",
      "AB"
    ),
  ])
  func inheritance(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  /// SuperCall gets the super constructor before it evaluates the
  /// arguments, and checks that it is a constructor after.
  @Test(arguments: [
    (
      "function A() { this.a = 'A' } class B extends A { constructor() { super(Object.setPrototypeOf(B, null)) } } "
        + "new B().a", "A"
    ),
    (
      "class A {} class B extends A { constructor(...xs) { super(...xs, Object.setPrototypeOf(B, null)) } } "
        + "new B() instanceof A", "true"
    ),
    (
      "class A {} class B extends A { constructor() { super(f()) } } function f() { throw 'arguments first' } "
        + "Object.setPrototypeOf(B, Math.sin); try { new B() } catch (e) { e }", "arguments first"
    ),
    (
      "class A {} class B extends A {} Object.setPrototypeOf(B, Math.sin); new B()",
      "Uncaught TypeError: Super constructor is not a constructor"
    ),
  ])
  func superCallOrder(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  /// Every part of a class is strict mode code, its heritage and computed
  /// keys too, even in a sloppy function; the code around it stays sloppy.
  @Test(arguments: [
    (
      "function f() { class C { [Object.preventExtensions({}).p = 4]() {} } } try { f() } catch (e) { e.name }",
      "TypeError"
    ),
    (
      "function f() { var C = class extends (Object.preventExtensions({}).p = Object) {} } "
        + "try { f() } catch (e) { e.name }",
      "TypeError"
    ),
    (
      "function f() { class C { [undeclared = 1]() {} } } try { f() } catch (e) { e.name }",
      "ReferenceError"
    ),
    (
      "function f() { class C { [delete Object.prototype]() {} } } try { f() } catch (e) { e.name }",
      "TypeError"
    ),
    (
      "function f() { class C { ['k']() {} } Object.freeze({}).q = 5; return 'sloppy after' } f()",
      "sloppy after"
    ),
  ])
  func classCodeIsStrict(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
