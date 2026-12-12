import Testing

private let readError =
  "Uncaught TypeError: Cannot read private member #x from an object whose class did not declare it"

/// Private names (ECMA-262 sections 6.2.12, 7.3.26 to 7.3.32, and 15.7).
@Suite struct PrivateNameTests {
  @Test(
    arguments: [
      ("class A { #x = 1; get() { return this.#x } } new A().get()", "1"),
      ("class A { #x = 1; bump() { this.#x += 2; return this.#x } } new A().bump()", "3"),
      ("class A { #x = 1; bump() { return this.#x++ + this.#x } } new A().bump()", "3"),
      ("class A { #x; read() { return this.#x } } new A().read()", "undefined"),
      ("class A { #x = 1 } Object.getOwnPropertyNames(new A()).length", "0"),
      ("class A { #x = 1; static read(o) { return o.#x } } A.read({})", readError),
      (
        "class A { #x = 1; static write(o) { o.#x = 2 } } A.write({})",
        "Uncaught TypeError: Cannot write private member #x to an object whose class did not "
          + "declare it"
      ),
      (
        "class A { #x = 1; static has(o) { return #x in o } } A.has(new A()) + ',' + A.has({})",
        "true,false"
      ),
      (
        "class A { #x; static has(o) { return #x in o } } A.has(1)",
        "Uncaught TypeError: Cannot use 'in' to look for a private name in a value that is not "
          + "an object"
      ),
      ("class A { #x = 1; f() { [this.#x] = [5]; return this.#x } } new A().f()", "5"),
      ("class A { #x = 1; f(o) { return o?.#x } } new A().f(undefined)", "undefined"),
    ] as [(String, String)])
  func fields(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(
    arguments: [
      ("class A { #m() { return this.v } v = 4; call() { return this.#m() } } new A().call()", "4"),
      ("class A { #m() {} name() { return this.#m.name } } new A().name()", "#m"),
      (
        "class A { #m() {} set() { this.#m = 1 } } new A().set()",
        "Uncaught TypeError: Cannot assign to private method #m"
      ),
      ("class A { get #g() { return 7 } read() { return this.#g } } new A().read()", "7"),
      (
        "class A { #v = 0; set #s(x) { this.#v = x } f() { this.#s = 9; return this.#v } } "
          + "new A().f()",
        "9"
      ),
      (
        "class A { get #g() { return 1 } f() { this.#g = 1 } } new A().f()",
        "Uncaught TypeError: '#g' was defined without a setter"
      ),
      (
        "class A { set #s(x) {} f() { return this.#s } } new A().f()",
        "Uncaught TypeError: '#s' was defined without a getter"
      ),
      ("class A { #m() {} static has(o) { return #m in o } } A.has(new A())", "true"),
    ] as [(String, String)])
  func methodsAndAccessors(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(
    arguments: [
      ("class A { static #x = 3; static read() { return A.#x } } A.read()", "3"),
      ("class A { static #m() { return 5 } static call() { return A.#m() } } A.call()", "5"),
      (
        "class A { static #x = 3; static read(o) { return o.#x } } class B extends A {} A.read(B)",
        readError
      ),
      (
        "class O { #x = 1; static make() { return class { f(o) { return o.#x } } } } "
          + "new (O.make())().f(new O())",
        "1"
      ),
      (
        "function C() { return class { #x = 1; static read(o) { return o.#x } } } "
          + "C().read(new (C())())",
        readError
      ),
      (
        "class B { constructor(o) { return o } } "
          + "class A extends B { #x = 1; static read(o) { return o.#x } } "
          + "const o = {}; new A(o); A.read(o)",
        "1"
      ),
      (
        "class B { constructor(o) { return o } } class A extends B { #x = 1 } "
          + "const o = {}; new A(o); new A(o)",
        "Uncaught TypeError: Cannot initialize #x twice on the same object"
      ),
    ] as [(String, String)])
  func staticAndNested(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
