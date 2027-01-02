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

  @Test func listsTheImagesStylesNameOnceEachInOrder() {
    var tree = StyledTree()
    let root = tree.setRoot(style: style(.url(tile)), origin: .init(node: 1))
    let other = ImageReference(url: "other.png")
    let hidden = ImageReference(url: "hidden.png")
    var unseen = style(.url(hidden))
    unseen.display = .none
    let parent = tree.appendElement(style: unseen, origin: .init(node: 2), to: root)
    tree.appendElement(style: style(.url(hidden)), origin: .init(node: 3), to: parent)
    tree.appendElement(
      style: style(.url(other), .none, .url(tile)), origin: .init(node: 4), to: root)

    #expect(tree.imageReferences == [tile, other])
  }

  private func style(_ images: BackgroundImage...) -> ComputedStyle {
    var style = ComputedStyle()
    style.backgroundImage = images
    return style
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
