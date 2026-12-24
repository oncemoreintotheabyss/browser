import ScriptEngineInterface
import Testing

@Suite struct ScriptSourceTests {
  @Test func anExternalScriptStartsOnLineOne() {
    let source = ScriptSource(text: "run()", url: "https://example.org/app.js")

    #expect(source.startLine == 1)
  }

  @Test func aScriptBelongsToNoElementUnlessTold() {
    let source = ScriptSource(text: "run()", url: "https://example.org/app.js")

    #expect(source.element == nil)
  }

  @Test func anErrorKnowsOnlyItsMessageUnlessTold() {
    let error = ScriptError(message: "ReferenceError: x is not defined")

    #expect(error.url == nil && error.line == nil && error.column == nil)
  }
}
