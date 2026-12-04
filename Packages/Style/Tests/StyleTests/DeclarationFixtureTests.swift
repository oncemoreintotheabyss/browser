import CSSParser
import Style
import Testing

/// What declarations parse to: `Tests/Fixtures/Declarations/`. Each
/// `<name>.css` is a declaration list, one declaration per line, and
/// `<name>.parsed` lists each declaration's source text followed by the
/// longhands it sets, indented, or `invalid` when it is dropped.
///
/// To record the `.parsed` file of a new fixture, run
/// `STYLE_RECORD_FIXTURES=1 script/test`, then read the result.
struct DeclarationFixtureTests {
  @Test(arguments: Fixtures.names(in: "Declarations", withExtension: "css"))
  func declarationsParseToTheirLonghands(name: String) throws {
    let source = try Fixtures.text("Declarations/\(name).css")
    var parser = CSSSyntaxParser(source)
    let bytes = Array(source.utf8)
    var output = ""
    for declaration in parser.parseDeclarationList() {
      let text = String(decoding: bytes[declaration.sourceRange], as: UTF8.self)
      output += text + "\n"
      let longhands = DeclarationParser.parse(declaration)
      if longhands.isEmpty { output += "  invalid\n" }
      for longhand in longhands {
        output += "  \(longhand.property.name): \(ValueDescription.declared(longhand.value))\n"
      }
    }
    try Fixtures.expectGolden(output, at: "Declarations/\(name).parsed")
  }

  @Test
  func fixturesExist() {
    #expect(!Fixtures.names(in: "Declarations", withExtension: "css").isEmpty)
  }
}
