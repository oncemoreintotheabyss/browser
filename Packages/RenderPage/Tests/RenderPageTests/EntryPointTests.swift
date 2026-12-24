import DisplayList
import Foundation
import Raster
import RenderPage
import Testing

/// The stages a page can start from, and reading the arguments.
@Suite struct EntryPointTests {
  private let packages = ReferenceImage.packages

  @Test func fragmentTreeIsPaintedAndRasterized() async throws {
    let input = RenderOptions.Input.fragmentTree(
      packages.appending(path: "Layout/Tests/Fixtures/fragment-trees/nested-blocks.json"),
      styledTree: packages.appending(path: "StyleOutput/Tests/Fixtures/nested-blocks.json")
    )
    let png = try await PagePipeline(viewport: Size(width: 400, height: 300)).png(of: input)
    let bitmap = try ReferenceImage.bitmap(png: png, scale: 1)
    #expect(bitmap.width == 400 && bitmap.height == 300)
    // The blue box at (134, 61) in nested-blocks' fragment tree.
    #expect(bitmap.pixel(column: 140, row: 70) == Pixel(red: 0, green: 0, blue: 255))
  }

  @Test func htmlIsParsedStyledAndDrawn() async throws {
    let input = RenderOptions.Input.html(
      ReferenceImage.fixtures.appending(path: "samples/boxes.html")
    )
    let png = try await PagePipeline(viewport: Size(width: 400, height: 300)).png(of: input)
    let bitmap = try ReferenceImage.bitmap(png: png, scale: 1)
    // The body's background, from the page's own style sheet, on the canvas.
    #expect(bitmap.pixel(column: 2, row: 290) == Pixel(red: 244, green: 244, blue: 255))
  }

  @Test func linkedAndImportedStylesheetsAreReadFromBesideTheFile() async throws {
    let input = RenderOptions.Input.html(
      ReferenceImage.fixtures.appending(path: "linked/page.html")
    )
    let png = try await PagePipeline(viewport: Size(width: 400, height: 300)).png(of: input)
    let bitmap = try ReferenceImage.bitmap(png: png, scale: 1)
    // The body's background from styles/linked.css, and the box's from the
    // stylesheet it imports, styles/imported.css.
    #expect(bitmap.pixel(column: 2, row: 290) == Pixel(red: 244, green: 244, blue: 255))
    #expect(bitmap.pixel(column: 2, row: 50) == Pixel(red: 0, green: 128, blue: 0))
  }

  @Test func stylesheetsOutsideTheReadableFoldersAreMissing() async throws {
    let page = ReferenceImage.fixtures.appending(path: "linked/page.html")
    let pipeline = PagePipeline(
      viewport: Size(width: 400, height: 300),
      readableFolders: [ReferenceImage.fixtures.appending(path: "samples")])
    let bitmap = try ReferenceImage.bitmap(png: try await pipeline.png(of: .html(page)), scale: 1)
    #expect(bitmap.pixel(column: 2, row: 290) == Pixel(red: 255, green: 255, blue: 255))
  }

  @Test func stylesheetsInsideTheReadableFoldersAreRead() async throws {
    let page = ReferenceImage.fixtures.appending(path: "linked/page.html")
    let pipeline = PagePipeline(
      viewport: Size(width: 400, height: 300),
      readableFolders: [ReferenceImage.fixtures.appending(path: "linked/styles")])
    let bitmap = try ReferenceImage.bitmap(png: try await pipeline.png(of: .html(page)), scale: 1)
    #expect(bitmap.pixel(column: 2, row: 50) == Pixel(red: 0, green: 128, blue: 0))
  }

  @Test func quirksModeHTMLIsLaidOutInQuirksMode() async throws {
    let input = RenderOptions.Input.html(
      ReferenceImage.fixtures.appending(path: "quirks/percentage-height.html")
    )
    let png = try await PagePipeline(viewport: Size(width: 400, height: 300)).png(of: input)
    let bitmap = try ReferenceImage.bitmap(png: png, scale: 1)
    // The page has no doctype, so the box's `height: 100%` resolves against
    // the viewport through `body` and `html` (Quirks Mode, section 3.5).
    #expect(bitmap.pixel(column: 2, row: 290) == Pixel(red: 0, green: 128, blue: 0))
  }

  @Test func styledTreeIsLaidOutPaintedAndRasterized() async throws {
    let input = RenderOptions.Input.styledTree(
      packages.appending(path: "StyleOutput/Tests/Fixtures/nested-blocks.json")
    )
    let png = try await PagePipeline(viewport: Size(width: 400, height: 300)).png(of: input)
    let bitmap = try ReferenceImage.bitmap(png: png, scale: 1)
    #expect(bitmap.pixel(column: 140, row: 70) == Pixel(red: 0, green: 0, blue: 255))
  }

  @Test func readsHTML() throws {
    let options = try RenderOptions(arguments: ["--html", "page.html", "--output", "page.png"])
    #expect(options.input == .html(URL(filePath: "page.html")))
  }

  @Test func displayListIsRasterized() async throws {
    let input = RenderOptions.Input.displayList(
      packages.appending(path: "DisplayList/Tests/Fixtures/boxes.json")
    )
    let png = try await PagePipeline(viewport: Size(width: 400, height: 200), scale: 2).png(
      of: input)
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
    #expect(throws: RenderError.unknownArgument("--xml")) {
      try RenderOptions(arguments: ["--xml", "a.xml"])
    }
    #expect(throws: RenderError.ambiguousInput) {
      try RenderOptions(arguments: [
        "--html", "a.html", "--styled-tree", "b.json", "--output", "c.png",
      ])
    }
    #expect(throws: RenderError.missingValue("--output")) {
      try RenderOptions(arguments: ["--display-list", "a.json", "--output"])
    }
  }
}
