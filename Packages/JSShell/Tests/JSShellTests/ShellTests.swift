import Testing

@testable import JSShell

/// The shell keeps one realm across inputs and shows results like a
/// console.
@Suite struct ShellTests {
  @Test func linesShareOneRealm() {
    var shell = Shell { _ in }
    #expect(shell.evaluate("1 + 2 * 3") == .value("7"))
    #expect(shell.evaluate("let greeting = 'hello'") == .value("undefined"))
    #expect(shell.evaluate("function shout(s) { return s + '!' }") == .value("undefined"))
    #expect(shell.evaluate("shout(greeting)") == .value("hello!"))
    #expect(shell.evaluate("const add = (a) => (b) => a + b; add(2)(3)") == .value("5"))
  }

  @Test func errorsAreShown() {
    var shell = Shell { _ in }
    #expect(shell.evaluate("missing") == .error("Uncaught ReferenceError: missing is not defined"))
    #expect(shell.evaluate("throw 42") == .error("Uncaught 42"))
    #expect(shell.evaluate("1 +* 2") == .error("SyntaxError: Unexpected token"))
  }

  @Test func unfinishedInputAsksForMore() {
    var shell = Shell { _ in }
    #expect(shell.evaluate("function f() {") == .incomplete)
    #expect(shell.evaluate("function f() {\n return 1 }\nf()") == .value("1"))
  }

  @Test func printWritesLines() {
    final class Lines { var all: [String] = [] }
    let lines = Lines()
    var shell = Shell { lines.all.append($0) }
    _ = shell.evaluate("print('a', 1, true); print([1, 2])")
    #expect(lines.all == ["a 1 true", "1,2"])
  }

  @Test func promiseJobsRunAfterTheInput() {
    final class Lines { var all: [String] = [] }
    let lines = Lines()
    var shell = Shell { lines.all.append($0) }
    #expect(shell.evaluate("Promise.resolve(1).then(print); 2") == .value("2"))
    #expect(lines.all.isEmpty)
    #expect(shell.runPendingJobs() == nil)
    #expect(lines.all == ["1"])
  }

  @Test func promiseJobsRunAfterAnInputThatThrows() {
    final class Lines { var all: [String] = [] }
    let lines = Lines()
    var shell = Shell { lines.all.append($0) }
    _ = shell.evaluate("Promise.resolve('queued').then(print); throw 1")
    #expect(shell.runPendingJobs() == nil)
    #expect(lines.all == ["queued"])
  }
}
