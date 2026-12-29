import Style
import Testing

/// What stylesheets read to: `Tests/Fixtures/Stylesheets/`. Each
/// `<name>.css` is a stylesheet and `<name>.parsed` lists its items in
/// order: layers named by `@layer`, and style rules with their selectors,
/// layer, `@scope` ranges, whether their media conditions match an 800 by
/// 600 viewport, and declarations; then the `@import` rules.
///
/// To record the `.parsed` file of a new fixture, run
/// `STYLE_RECORD_FIXTURES=1 script/test`, then read the result.
struct StylesheetFixtureTests {
  static let environment = MediaEnvironment(width: 800, height: 600)

  @Test(arguments: Fixtures.names(in: "Stylesheets", withExtension: "css"))
  func stylesheetReadsToItsRules(name: String) throws {
    let sheet = Stylesheet(parsing: try Fixtures.text("Stylesheets/\(name).css"), origin: .author)
    var output = ""
    for item in sheet.items {
      switch item {
      case .layer(let layer, let conditions):
        output += "@layer \(Self.describe(layer))\(Self.describe(conditions))\n"
      case .keyframes(let rule):
        output += Self.describe(rule)
      case .styleRule(let rule):
        var line = "rule \(rule.selectors.serialization)"
        if let layer = rule.layer { line += " layer(\(Self.describe(layer)))" }
        for scope in rule.scopes { line += " \(Self.describe(scope))" }
        output += line + Self.describe(rule.conditions) + "\n"
        for declaration in rule.declarations {
          let value = ValueDescription.declared(declaration.declaration.value)
          let important = declaration.isImportant ? " !important" : ""
          output += "  \(declaration.declaration.property.name): \(value)\(important)\n"
        }
      }
    }
    for rule in sheet.imports {
      let layer = rule.layer.map { " layer(\(Self.describe($0)))" } ?? ""
      output += "@import \(rule.url)\(layer) media \(rule.media.matches(Self.environment))\n"
    }
    try Fixtures.expectGolden(output, at: "Stylesheets/\(name).parsed")
  }

  static func describe(_ layer: LayerName) -> String {
    layer.segments.map { segment in
      switch segment {
      case .anonymous(let number): "<anonymous \(number)>"
      case .named(let name): name
      }
    }.joined(separator: ".")
  }

  static func describe(_ rule: KeyframesRule) -> String {
    var output = "@keyframes \(rule.name.debugDescription)"
    if let layer = rule.layer { output += " layer(\(describe(layer)))" }
    output += describe(rule.conditions) + "\n"
    for keyframe in rule.keyframes {
      output += "  keyframe \(keyframe.offsets.map { "\($0 * 100)%" }.joined(separator: ", "))\n"
      for declaration in keyframe.declarations {
        let value = ValueDescription.declared(declaration.value)
        output += "    \(declaration.property.name): \(value)\n"
      }
    }
    return output
  }

  static func describe(_ scope: ScopeRange) -> String {
    let end = scope.end.map { " to (\($0.serialization))" } ?? ""
    return "scope(\(scope.start?.serialization ?? "implicit"))\(end)"
  }

  static func describe(_ conditions: [MediaQueryList]) -> String {
    guard !conditions.isEmpty else { return "" }
    let matches = conditions.allSatisfy { $0.matches(environment) }
    return " media \(matches)"
  }

  @Test
  func fixturesExist() {
    #expect(!Fixtures.names(in: "Stylesheets", withExtension: "css").isEmpty)
  }
}
