import DisplayList
import Foundation
import Testing

@testable import Images

@Suite struct ImageCacheTests {
  /// 4 by 2 pixels, 32 bytes decoded.
  let small: DecodedImage
  /// 32 by 16 pixels, 2048 bytes decoded.
  let large: DecodedImage

  init() throws {
    small = try ImageDecoder().decode(Fixtures.data("rgba-4x2.png"))
    large = try ImageDecoder().decode(Fixtures.data("rgb-32x16.jpeg"))
  }

  func identifier(_ number: UInt64) -> ImageIdentifier { ImageIdentifier(rawValue: number) }

  @Test func storesAndCounts() {
    let cache = ImageCache(byteBudget: 4096)
    #expect(small.byteCount == 32)
    #expect(cache.insert(small, for: identifier(1)))
    #expect(cache.insert(large, for: identifier(2)))
    #expect(cache.count == 2)
    #expect(cache.byteCount == 2080)
    #expect(cache.image(for: identifier(1))?.image === small.image)
    #expect(cache.image(for: identifier(3)) == nil)
  }

  @Test func replacingAnImageRecountsItsBytes() {
    let cache = ImageCache(byteBudget: 4096)
    cache.insert(large, for: identifier(1))
    cache.insert(small, for: identifier(1))
    #expect(cache.byteCount == 32)
  }

  @Test func dropsTheLeastRecentlyUsedWhenOverBudget() {
    let cache = ImageCache(byteBudget: 4096)
    cache.insert(small, for: identifier(1))
    cache.insert(large, for: identifier(2))
    // Image 1 was stored first but looked at since: image 2 goes.
    _ = cache.image(for: identifier(1))
    cache.insert(large, for: identifier(3))
    #expect(cache.image(for: identifier(1)) != nil)
    #expect(cache.image(for: identifier(2)) == nil)
    #expect(cache.image(for: identifier(3)) != nil)
    #expect(cache.byteCount == 2080)
  }

  @Test func refusesAnImageLargerThanTheBudget() {
    let cache = ImageCache(byteBudget: 1000)
    cache.insert(small, for: identifier(1))
    #expect(!cache.insert(large, for: identifier(2)))
    #expect(cache.image(for: identifier(1)) != nil)
  }

  @Test func removes() {
    let cache = ImageCache(byteBudget: 4096)
    cache.insert(small, for: identifier(1))
    cache.remove(identifier(1))
    #expect(cache.count == 0)
    #expect(cache.byteCount == 0)
  }

  /// DisplayList's `images.json` draws image 1 twice and image 2, which no
  /// one has been given.
  @Test func handsRasterTheImagesADisplayListNames() throws {
    let url = Fixtures.package.appending(path: "../DisplayList/Tests/Fixtures/images.json")
    let displayList = try JSONDecoder().decode(DisplayList.self, from: Data(contentsOf: url))
    let cache = ImageCache(byteBudget: 4096)
    cache.insert(small, for: identifier(1))
    cache.insert(large, for: identifier(7))
    let images = cache.rasterImages(for: displayList)
    #expect(Array(images.keys) == [identifier(1)])
    #expect(images[identifier(1)] === small.image)
  }

  @Test func sharedBetweenTasks() async {
    let cache = ImageCache(byteBudget: 32 * 50)
    let image = small
    await withTaskGroup { group in
      for number in 0..<200 {
        group.addTask {
          cache.insert(image, for: ImageIdentifier(rawValue: UInt64(number)))
          _ = cache.image(for: ImageIdentifier(rawValue: UInt64(number / 2)))
        }
      }
    }
    #expect(cache.count == 50)
    #expect(cache.byteCount == 32 * 50)
  }
}
