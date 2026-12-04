import Foundation
import Testing
import WebIDL

/// Writes interfaces of web-platform-tests' `interfaces/` flattened, with everything they
/// inherit and include, and compares them with `Tests/Fixtures/Flattened/<name>.txt`, so a
/// reader can check the merged model by eye. `WEBIDL_RECORD_FIXTURES=1` writes a missing one.
@Suite struct WPTFlattenedInterfaceTests {
  @Test(arguments: ["Element", "Node"])
  func flattenedInterfaceMatches(name: String) throws {
    let model = try WPTInterfacesValidationTests.model()
    let interface = try #require(model.interfaces[name])
    let actual = IDLWriter().writeFlattened(interface, in: model)
    let url = Fixture.root.appending(path: "Flattened").appending(path: "\(name).txt")
    let recording = ProcessInfo.processInfo.environment["WEBIDL_RECORD_FIXTURES"] != nil
    if recording && !FileManager.default.fileExists(atPath: url.path) {
      try actual.write(to: url, atomically: true, encoding: .utf8)
    }
    #expect(actual == (try String(contentsOf: url, encoding: .utf8)))
  }
}
