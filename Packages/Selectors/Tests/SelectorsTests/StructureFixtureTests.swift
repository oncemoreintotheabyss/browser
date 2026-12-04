import Foundation
import Selectors
import Testing

/// What selectors parse to, as data: `Tests/Fixtures/Structure/`. Each
/// `<name>.css` holds a selector list and `<name>.parsed` holds what Swift's
/// `dump` prints for the result. The serialization fixtures cannot tell
/// two structures apart that are written the same; these can.
///
/// Every fixture is parsed with the prefix `svg` declared. Those whose name
/// starts with `default-namespace` also have XHTML as the default namespace.
///
/// To record the `.parsed` file of a new fixture, run
/// `SELECTORS_RECORD_FIXTURES=1 script/test`, then read the result: it is
/// only as right as the parser that wrote it.
struct StructureFixtureTests {
  @Test(arguments: Fixtures.names(in: "Structure", withExtension: "css"))
  func selectorListParsesToItsStructure(name: String) throws {
    let folder = Fixtures.folder.appending(path: "Structure")
    let source = try String(contentsOf: folder.appending(path: "\(name).css"), encoding: .utf8)
    let namespaces = SelectorNamespaces(
      defaultNamespace: name.hasPrefix("default-namespace") ? "http://www.w3.org/1999/xhtml" : nil,
      prefixes: ["svg": "http://www.w3.org/2000/svg"]
    )
    let list = SelectorParser(namespaces: namespaces).parseSelectorList(source)

    var description = ""
    dump(list, to: &description)
    let parsedFile = folder.appending(path: "\(name).parsed")
    if ProcessInfo.processInfo.environment["SELECTORS_RECORD_FIXTURES"] != nil {
      try description.write(to: parsedFile, atomically: true, encoding: .utf8)
    }
    let expected = try String(contentsOf: parsedFile, encoding: .utf8)
    #expect(description == expected)
  }

  @Test
  func fixturesExist() {
    #expect(!Fixtures.names(in: "Structure", withExtension: "css").isEmpty)
  }
}
