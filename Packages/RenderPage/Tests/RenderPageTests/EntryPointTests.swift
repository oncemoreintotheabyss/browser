import DisplayList
import Foundation
import Raster
import RenderPage
import Testing

/// The stages a page can start from, and reading the arguments.
@Suite struct EntryPointTests {
  private let packages = ReferenceImage.packages

  @Test func fragmentTreeIsPaintedAndRasterized() throws {
    let input = RenderOptions.Input.fragmentTree(
      packages.appending(path: "Layout/Tests/Fixtures/fragment-trees/nested-blocks.json"),
      styledTree: packages.appending(path: "StyleOutput/Tests/Fixtures/nested-blocks.json")
    )
    let png = try PagePipeline(viewport: Size(width: 400, height: 300)).png(of: input)
    let bitmap = try ReferenceImage.bitmap(png: png, scale: 1)
    #expect(bitmap.width == 400 && bitmap.height == 300)
    // The blue box at (134, 61) in nested-blocks' fragment tree.
    #expect(bitmap.pixel(column: 140, row: 70) == Pixel(red: 0, green: 0, blue: 255))
  }

  @Test func displayListIsRasterized() throws {
    let input = RenderOptions.Input.displayList(
      packages.appending(path: "DisplayList/Tests/Fixtures/boxes.json")
    )
    let png = try PagePipeline(viewport: Size(width: 400, height: 200), scale: 2).png(of: input)
    let bitmap = try ReferenceImage.bitmap(png: png, scale: 2)
    #expect(bitmap.width == 800 && bitmap.height == 400)
  }

  @Test func readsEveryArgument() throws {
    let options = try RenderOptions(
      arguments: [
        "--styled-tree", "page.json", "--fragment-tree", "fragments.json", "--output", "page.png",
        "--width", "400", "--height", "300", "--scale", "2",
      ]
    )
    let expected = RenderOptions(
      input: .fragmentTree(URL(filePath: "fragments.json"), styledTree: URL(filePath: "page.json")),
      output: URL(filePath: "page.png"),
      width: 400,
      height: 300,
      scale: 2
    )
    #expect(options == expected)
  }

  @Test func defaultsToAnEightHundredBySixHundredViewportAtOneX() throws {
    let options = try RenderOptions(arguments: [
      "--display-list", "list.json", "--output", "list.png",
    ])
    #expect(
      options
        == RenderOptions(
          input: .displayList(URL(filePath: "list.json")), output: URL(filePath: "list.png")))
  }

  @Test func refusesWhatItCannotRead() {
    #expect(throws: RenderError.missingArgument("--output")) {
      try RenderOptions(arguments: ["--styled-tree", "page.json"])
    }
    #expect(throws: RenderError.ambiguousInput) {
      try RenderOptions(arguments: [
        "--display-list", "a.json", "--styled-tree", "b.json", "--output", "c.png",
      ])
    }
    #expect(throws: RenderError.notAPositiveNumber("--scale", "zero")) {
      try RenderOptions(arguments: [
        "--display-list", "a.json", "--output", "c.png", "--scale", "zero",
      ])
    }
    #expect(throws: RenderError.unknownArgument("--html")) {
      try RenderOptions(arguments: ["--html", "a.html"])
    }
    #expect(throws: RenderError.missingValue("--output")) {
      try RenderOptions(arguments: ["--display-list", "a.json", "--output"])
    }
  }
}
