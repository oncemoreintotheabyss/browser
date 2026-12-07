import Foundation
import StyleOutput
import Testing

@Suite struct ReplacedContentTests {
  private let loaded = ReplacedContent(image: 1, naturalWidth: 4, naturalHeight: 2)

  @Test func elementsAreNotReplacedUntilSaidSo() {
    var tree = StyledTree()
    let root = tree.setRoot(style: ComputedStyle(), origin: .init(node: 1))

    #expect(tree.replacedContent(of: root) == nil)
  }

  @Test func keepsWhatAnElementShows() {
    var tree = StyledTree()
    let root = tree.setRoot(style: ComputedStyle(), origin: .init(node: 1))
    let image = tree.appendElement(style: ComputedStyle(), origin: .init(node: 2), to: root)

    tree.setReplacedContent(loaded, of: image)

    #expect(tree.replacedContent(of: image) == loaded)
    #expect(tree.replacedContent(of: root) == nil)
  }

  @Test func anImageNotLoadedHasNoNaturalSize() {
    let broken = ReplacedContent()

    #expect(broken.image == nil)
    #expect(broken.naturalWidth == nil)
    #expect(broken.naturalHeight == nil)
    #expect(broken.naturalAspectRatio == nil)
  }

  @Test func naturalAspectRatioIsWidthOverHeight() {
    #expect(loaded.naturalAspectRatio == 2)
    #expect(ReplacedContent(image: 1, naturalWidth: 4, naturalHeight: 0).naturalAspectRatio == nil)
  }

  @Test func readsTheImagesFixture() throws {
    let tree = try Fixture.images.styledTree()
    let replaced = (0..<tree.count).map(StyledNodeID.init(index:))
      .compactMap { tree.replacedContent(of: $0) }

    #expect(
      replaced == [
        loaded,
        ReplacedContent(),
        ReplacedContent(
          image: 1, naturalWidth: 2, naturalHeight: 1, pixelWidth: 4, pixelHeight: 2),
      ])
  }

  @Test func writesReplacedContentInItsElement() throws {
    var tree = StyledTree()
    let root = tree.setRoot(style: ComputedStyle(), origin: .init(node: 1))
    tree.setReplacedContent(loaded, of: root)

    let json = String(decoding: try JSONEncoder().encode(tree), as: UTF8.self)

    #expect(json.contains(#""replaced":{"#))
    #expect(try JSONDecoder().decode(StyledTree.self, from: Data(json.utf8)) == tree)
  }
}
