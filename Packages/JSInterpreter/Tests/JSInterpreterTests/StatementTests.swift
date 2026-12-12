import JSHeap
import JSInterpreter
import Testing

/// Statements, functions, closures, and exceptions (ECMA-262 sections 14
/// and 15).
@Suite struct StatementTests {
  @Test(arguments: [
    ("var total = 0; for (var i = 1; i <= 10; i++) total += i; total", "55"),
    ("let n = 0; while (n < 5) n++; n", "5"),
    ("let n = 0; do { n += 2 } while (n < 7); n", "8"),
    ("let s = ''; for (const k in { a: 1, b: 2 }) s += k; s", "ab"),
    ("let s = 0; for (const v of [1, 2, 3]) s += v; s", "6"),
    ("outer: for (;;) { for (;;) { break outer } } 'out'", "out"),
    ("let c = 0; for (let i = 0; i < 5; i++) { if (i % 2) continue; c++ } c", "3"),
    (
      "function f(x) { switch (x) { case 1: return 'one'; default: return 'other'; "
        + "case 2: return 'two' } } f(2) + f(3)",
      "twoother"
    ),
    (
      "let r = []; switch (1) { case 1: r.push(1); case 2: r.push(2); break; case 3: r.push(3) } r",
      "[1, 2]"
    ),
    ("if (0) 'a'; else 'b'", "b"),
  ])
  func controlFlow(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("function add(a, b) { return a + b } add(2, 3)", "5"),
    ("function f(a, b = a + 1) { return b } f(1)", "2"),
    ("function f(...rest) { return rest.length } f(1, 2, 3)", "3"),
    ("function f() { return arguments.length } f(1, 2)", "2"),
    (
      "function f() { var t = typeof arguments; var r = 1; return t + (() => r)() } f()",
      "object1"
    ),
    ("const f = (x) => x * 2; f(21)", "42"),
    ("function counter() { let n = 0; return () => ++n } const c = counter(); c(); c(); c()", "3"),
    ("let fs = []; for (let i = 0; i < 3; i++) fs.push(() => i); fs[0]() + fs[1]() + fs[2]()", "3"),
    ("function fact(n) { return n <= 1 ? 1 : n * fact(n - 1) } fact(10)", "3628800"),
    ("const o = { x: 1, getX() { return this.x } }; o.getX()", "1"),
    ("const o = { get double() { return this.v * 2 }, v: 4 }; o.double", "8"),
    ("function P(x) { this.x = x } new P(7).x", "7"),
    ("const { a, b: [c, d = 4] } = { a: 1, b: [3] }; a + c + d", "8"),
    ("let x, y; [x, y] = [1, 2]; [x, y] = [y, x]; x * 10 + y", "21"),
    ("(function f(n) { return n ? f(n - 1) + 1 : 0 })(5)", "5"),
    ("var f = function () {}; f.name", "f"),
    ("Math.max(1, 3, 2) + Math.floor(-0.5) + Math.round(2.5)", "5"),
    ("function f(a, b) {} f.length", "2"),
    ("(() => this)() === globalThis", "true"),
    ("Function.prototype.call.call(function () { return this.v }, { v: 9 })", "9"),
  ])
  func functions(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("try { throw 1 } catch (e) { e + 1 }", "2"),
    ("let log = ''; try { log += 'a' } finally { log += 'b' } log", "ab"),
    (
      "function f() { try { return 'try' } finally { log = 'finally' } } var log; f() + log",
      "tryfinally"
    ),
    ("function f() { for (;;) { try { break } finally { return 'f' } } } f()", "f"),
    ("null.x", "Uncaught TypeError: Cannot read properties of null (reading 'x')"),
    ("undefinedName", "Uncaught ReferenceError: undefinedName is not defined"),
    ("x; let x = 1", "Uncaught ReferenceError: Cannot access 'x' before initialization"),
    (
      "{ f(); let y = 2; function f() { return y } }",
      "Uncaught ReferenceError: Cannot access 'y' before initialization"
    ),
    ("const c = 1; c = 2", "Uncaught TypeError: Assignment to constant variable 'c'"),
    ("try { null() } catch (e) { e instanceof TypeError }", "true"),
    ("new Error('boom').message", "boom"),
    ("String(new RangeError('r'))", "RangeError: r"),
    ("throw new SyntaxError('s')", "Uncaught SyntaxError: s"),
    ("function f() { f() } try { f() } catch (e) { e.constructor === RangeError }", "true"),
  ])
  func exceptions(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test func globalsPersistAcrossScripts() {
    var runtime = JSRuntime()
    #expect(
      evaluate("let a = 1; var b = 2; function c() { return a + b }", in: &runtime) == "undefined")
    #expect(evaluate("a = 10; c()", in: &runtime) == "12")
    #expect(
      evaluate("let a = 3", in: &runtime)
        == "Uncaught SyntaxError: Identifier 'a' has already been declared")
  }

  @Test func survivesCollectionAtEverySafepoint() {
    let source = """
      function make(n) { const items = []; for (let i = 0; i < n; i++) items.push({ i, s: 'v' + i }); return items }
      let total = 0;
      for (const item of make(50)) total += item.i;
      total
      """
    #expect(evaluate(source, policy: .stress) == "1225")
  }
}
