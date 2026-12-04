/// The parts of a test262 test's front matter that matter to a parser.
///
/// The front matter is YAML between `/*---` and `---*/`.
struct Test262Metadata: Equatable, Sendable {
  /// How a test is to be parsed.
  enum Mode: String, Sendable, CaseIterable {
    case module
    case sloppy
    case strict
  }

  /// The `flags` list, such as `module`, `raw`, `onlyStrict`, `noStrict`.
  var flags: [String] = []

  /// The `features` list: the language features the test is about.
  var features: [String] = []

  /// The `phase` of the `negative` entry: `parse`, `resolution`, or `runtime`. `nil` for a positive
  /// test.
  var negativePhase: String?

  /// The `type` of the `negative` entry, such as `SyntaxError`.
  var negativeType: String?

  /// Whether the test expects a SyntaxError before any code runs.
  var isNegativeSyntax: Bool { negativePhase == "parse" }

  /// The ways the test is to be parsed: as a Module, or as a Script in sloppy mode, strict mode, or
  /// both. Strict mode means with a `"use strict"` directive in front, as the test262 harness does.
  var modes: [Mode] {
    if flags.contains("module") { return [.module] }
    if flags.contains("raw") || flags.contains("noStrict") { return [.sloppy] }
    if flags.contains("onlyStrict") { return [.strict] }
    return [.sloppy, .strict]
  }

  init(source: String) {
    guard let start = source.firstRange(of: "/*---"),
      let end = source[start.upperBound...].firstRange(of: "---*/")
    else { return }
    var parser = YAMLSubsetParser(text: String(source[start.upperBound..<end.lowerBound]))
    let document = parser.parse()
    flags = document["flags"]?.strings ?? []
    features = document["features"]?.strings ?? []
    negativePhase = document["negative"]?["phase"]?.string
    negativeType = document["negative"]?["type"]?.string
  }
}
