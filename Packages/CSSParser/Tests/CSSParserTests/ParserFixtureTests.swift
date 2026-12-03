import CSSParser
import Foundation
import Testing

/// Hand-written parser fixtures, one folder of `Tests/Fixtures/` per parser
/// entry point. Each `<name>.css` comes with a `<name>.parsed` holding what
/// the entry point produces, as ``SyntaxTreeDescription`` writes it, followed
/// by one line per parse error.
///
/// To record the `.parsed` file of a new fixture, run
/// `CSS_PARSER_RECORD_FIXTURES=1 script/test`, then read the result: it is
/// only as right as the parser that wrote it.
struct ParserFixtureTests {
  @Test(arguments: TokenizerFixtureTests.names(in: "Stylesheets"))
  func stylesheetParsesToItsRules(name: String) throws {
    try expectParsed(fixture: name, in: "Stylesheets") { parser, description in
      description.append(parser.parseStylesheet())
    }
  }

  @Test(arguments: TokenizerFixtureTests.names(in: "DeclarationLists"))
  func declarationListParsesToItsDeclarations(name: String) throws {
    try expectParsed(fixture: name, in: "DeclarationLists") { parser, description in
      description.append(parser.parseDeclarationList())
    }
  }

  @Test(arguments: TokenizerFixtureTests.names(in: "Rules"))
  func ruleParsesToItself(name: String) throws {
    try expectParsed(fixture: name, in: "Rules") { parser, description in
      if let rule = parser.parseRule() {
        description.append(rule)
      } else {
        description.appendLine("syntax error", indentation: 0)
      }
    }
  }

  @Test(arguments: TokenizerFixtureTests.names(in: "Declarations"))
  func declarationParsesToItself(name: String) throws {
    try expectParsed(fixture: name, in: "Declarations") { parser, description in
      if let declaration = parser.parseDeclaration() {
        description.append(declaration)
      } else {
        description.appendLine("syntax error", indentation: 0)
      }
    }
  }

  @Test(arguments: ["DeclarationLists", "Declarations", "Rules", "Stylesheets"])
  func fixturesExist(folder: String) {
    #expect(!TokenizerFixtureTests.names(in: folder).isEmpty)
  }

  private func expectParsed(
    fixture name: String,
    in folder: String,
    parse: (inout CSSSyntaxParser, inout SyntaxTreeDescription) -> Void
  ) throws {
    let folder = TokenizerFixtureTests.fixtures.appending(path: folder)
    let source = try String(contentsOf: folder.appending(path: "\(name).css"), encoding: .utf8)
    var parser = CSSSyntaxParser(source)
    var description = SyntaxTreeDescription(source: source)
    parse(&parser, &description)
    description.append(parser.parseErrors)

    let parsedFile = folder.appending(path: "\(name).parsed")
    if ProcessInfo.processInfo.environment["CSS_PARSER_RECORD_FIXTURES"] != nil {
      try description.text.write(to: parsedFile, atomically: true, encoding: .utf8)
    }
    let expected = try String(contentsOf: parsedFile, encoding: .utf8)
    #expect(description.text == expected)
  }
}
