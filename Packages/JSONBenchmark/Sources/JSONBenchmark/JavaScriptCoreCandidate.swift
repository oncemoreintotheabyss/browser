import JavaScriptCore

/// JavaScriptCore's `JSON.parse` and `JSON.stringify`, through the framework: the industrial
/// baseline. The text is a string in the context before the timed work starts.
public final class JavaScriptCoreCandidate: JSONCandidate {
  public let name = "JavaScriptCore"
  private let context: JSContext

  public init() throws {
    guard let context = JSContext() else { throw CandidateFailure("no JavaScriptCore context") }
    self.context = context
  }

  public func prepare(_ text: String) {
    context.setObject(text, forKeyedSubscript: "benchmarkText" as NSString)
  }

  public func parse() throws {
    try evaluate("globalThis.parsed = JSON.parse(benchmarkText); undefined")
  }

  public func serialize() throws -> String {
    try evaluate("JSON.stringify(parsed)").toString()
  }

  @discardableResult
  private func evaluate(_ source: String) throws -> JSValue {
    let result = context.evaluateScript(source)
    if let exception = context.exception {
      context.exception = nil
      throw CandidateFailure("JavaScriptCore threw \(exception)")
    }
    guard let result else { throw CandidateFailure("JavaScriptCore returned nothing") }
    return result
  }
}
