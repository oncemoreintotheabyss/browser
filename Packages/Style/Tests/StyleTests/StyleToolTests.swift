import Foundation
import StyleOutput
import StyleTool
import Testing

/// `print-styles`: its arguments, and its two outputs for
/// `Tests/Fixtures/Tool/page.html`, in `page.txt` and `page.json`.
struct StyleToolTests {
  static let directory = Fixtures.folder.appending(path: "Tool")

  @Test
  func readsArguments() throws {
    let options = try StyleToolOptions(
      arguments: [
        "--json", "--width", "400", "--height", "300", "--user-stylesheet", "u.css", "a.html",
      ],
      relativeTo: Self.directory
    )
    #expect(options.format == .json)
    #expect(options.width == 400)
    #expect(options.height == 300)
    #expect(options.userStylesheets.map(\.lastPathComponent) == ["u.css"])
    #expect(options.input.lastPathComponent == "a.html")
  }

  @Test(arguments: [
    ["--width"], ["--width", "wide", "a.html"], ["a.html", "b.html"], ["--bogus"], [],
  ])
  func refusesBadArguments(_ arguments: [String]) {
    #expect(throws: StyleToolOptions.Failure.self) {
      try StyleToolOptions(arguments: arguments, relativeTo: Self.directory)
    }
  }

  @Test
  func printsReadableStyles() throws {
    let options = StyleToolOptions(input: Self.directory.appending(path: "page.html"))
    try Fixtures.expectGolden(try StylePrinter.output(for: options), at: "Tool/page.txt")
  }

  @Test
  func printsStyleOutputJSON() throws {
    var options = StyleToolOptions(input: Self.directory.appending(path: "page.html"))
    options.format = .json
    let json = try StylePrinter.output(for: options)
    try Fixtures.expectGolden(json, at: "Tool/page.json")
    // The JSON is StyleOutput's: it reads back into the same tree.
    let tree = try JSONDecoder().decode(StyledTree.self, from: Data(json.utf8))
    #expect(tree.count > 10)
  }
}
