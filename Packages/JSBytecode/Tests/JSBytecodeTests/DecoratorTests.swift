import JSBytecode
import Testing

/// Decorators parse, but are not compiled yet: a decorated class is a compile error rather than a
/// class whose decorators are ignored.
@Suite struct DecoratorTests {
  @Test(arguments: ["@a class A {}", "(@a class {})", "class A { @a m() {} }"])
  func decoratedClassIsNotCompiled(source: String) {
    #expect(throws: JSCompileError.self) {
      try JSCompiler.compileScript(source: source)
    }
  }

  @Test func undecoratedClassCompiles() throws {
    _ = try JSCompiler.compileScript(source: "class A { m() {} }")
  }
}
