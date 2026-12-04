/// The parts of a test262 test's front matter that matter to running it.
///
/// The front matter is YAML between `/*---` and `---*/`; INTERPRETING.md in
/// test262 says what each field asks of a runner.
struct Test262Metadata: Equatable, Sendable {
  /// How a test is to be run.
  enum Mode: String, Sendable, CaseIterable {
    case module
    case sloppy
    case strict
  }

  var flags: [String] = []
  var includes: [String] = []
  var features: [String] = []
  /// `parse`, `resolution`, or `runtime`; nil for a positive test.
  var negativePhase: String?
  /// The constructor name of the expected error, such as `SyntaxError`.
  var negativeType: String?

  /// The ways the test is to be run: as a Module, or as a Script in sloppy
  /// mode, strict mode (with `"use strict";` in front), or both.
  var modes: [Mode] {
    if flags.contains("module") { return [.module] }
    if flags.contains("raw") || flags.contains("noStrict") { return [.sloppy] }
    if flags.contains("onlyStrict") { return [.strict] }
    return [.sloppy, .strict]
  }

  /// Harness files to run first: none for a raw test, else `assert.js`,
  /// `sta.js`, `doneprintHandle.js` for an async test, then the includes.
  var harness: [String] {
    if flags.contains("raw") { return [] }
    var files = ["assert.js", "sta.js"]
    if flags.contains("async") { files.append("doneprintHandle.js") }
    return files + includes
  }

  init(source: String) {
    guard let start = source.firstRange(of: "/*---"),
      let end = source[start.upperBound...].firstRange(of: "---*/")
    else { return }
    var parser = YAMLSubsetParser(text: String(source[start.upperBound..<end.lowerBound]))
    let document = parser.parse()
    flags = document["flags"]?.strings ?? []
    includes = document["includes"]?.strings ?? []
    features = document["features"]?.strings ?? []
    negativePhase = document["negative"]?["phase"]?.string
    negativeType = document["negative"]?["type"]?.string
  }
}
