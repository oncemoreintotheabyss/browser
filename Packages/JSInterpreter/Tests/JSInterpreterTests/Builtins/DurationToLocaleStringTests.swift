import Testing

/// Temporal.Duration.prototype.toLocaleString, which formats as
/// Intl.DurationFormat does (ECMA-402).
@Suite struct DurationToLocaleStringTests {
  @Test(arguments: ["'en'", "'de', { style: 'long' }", "'en', { hours: 'numeric' }"])
  func formatsAsDurationFormat(_ arguments: String) {
    let duration = "Temporal.Duration.from({ hours: 1, minutes: 2, seconds: 3 })"
    let source = """
      \(duration).toLocaleString(\(arguments)) === \
      new Intl.DurationFormat(\(arguments)).format(\(duration))
      """
    #expect(evaluate(source) == "true")
  }

  @Test func badOptionsThrowAsTheConstructorDoes() {
    let source = """
      try { Temporal.Duration.from({ hours: 1 }).toLocaleString('en', { style: 'huge' }) }
      catch (error) { error.name }
      """
    #expect(evaluate(source) == "RangeError")
  }
}
