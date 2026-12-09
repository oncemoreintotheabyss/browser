import Foundation
import StyleOutput
import Testing

/// The images a styled tree's styles name by URL, as loaded.
@Suite struct LoadedImageTests {
  private let tile = ImageReference(url: "tile.png", baseURL: "https://example.test/style.css")
  private let loaded = ReplacedContent(image: 1, naturalWidth: 4, naturalHeight: 2)

  @Test func keepsWhatEachReferenceLoadedAs() {
    var tree = StyledTree()
    tree.setImage(loaded, for: tile)

    #expect(tree.image(for: tile) == loaded)
    #expect(tree.image(for: ImageReference(url: "tile.png")) == nil)
  }

  @Test func readsTheBackgroundsFixture() throws {
    let tree = try Fixture.backgrounds.styledTree()

    #expect(tree.image(for: tile) == loaded)
    #expect(tree.image(for: ImageReference(url: "missing.png")) == nil)
  }

  @Test func writesLoadedImagesAndReadsThemBack() throws {
    var tree = StyledTree()
    tree.setRoot(style: ComputedStyle(), origin: .init(node: 1))
    tree.setImage(loaded, for: tile)

    let decoded = try JSONDecoder().decode(StyledTree.self, from: JSONEncoder().encode(tree))

    #expect(decoded == tree)
  }
}
