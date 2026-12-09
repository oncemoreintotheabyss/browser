import CoreGraphics
import DisplayList
import Observation
import Raster

/// The pictures of a page's bands, drawn off the main actor and kept, so
/// scrolling back over a band only shows its picture again.
///
/// Pictures belong to one rendering: showing a new one drops the others.
/// At most `capacity` are kept, the least recently asked for going first.
@MainActor
@Observable
final class BandImageCache {
  /// How many pictures are kept by default: at 900 by 1024 CSS pixels and
  /// 2x a picture takes 7.4 MB, so about 180 MB.
  static let defaultCapacity = 24

  private(set) var images: [BandKey: CGImage] = [:]

  @ObservationIgnored let capacity: Int
  @ObservationIgnored private var rendering = 0
  @ObservationIgnored private var drawing: Set<BandKey> = []
  @ObservationIgnored private var recentlyUsed: [BandKey] = []

  /// Which bands to draw before they scroll into view. See
  /// `BandImageCache+Ahead`.
  @ObservationIgnored var bandsAhead = BandsAhead(count: 2)

  /// How many pictures have been drawn, for tests.
  @ObservationIgnored private(set) var drawCount = 0

  init(capacity: Int = defaultCapacity) {
    self.capacity = capacity
  }

  /// A new rendering is on screen: drops every picture of the others.
  func show(rendering: Int) {
    guard rendering != self.rendering else { return }
    self.rendering = rendering
    images = images.filter { $0.key.rendering == rendering }
    recentlyUsed.removeAll { $0.rendering != rendering }
  }

  /// Makes sure the picture for `key` is drawn: draws `displayList` at
  /// `size` off the main actor unless it is kept or already being drawn.
  /// A picture of a rendering no longer shown when it is done is dropped.
  /// `decodedImages` are the page's images the list's `drawImage` commands
  /// name.
  func draw(
    _ key: BandKey,
    displayList: DisplayList,
    size: Size,
    decodedImages: [ImageIdentifier: CGImage] = [:]
  ) async {
    if images[key] != nil {
      return markUsed(key)
    }
    guard key.rendering == rendering, drawing.insert(key).inserted else { return }
    drawCount += 1
    let resources = RasterResources(images: decodedImages)
    let image = await Self.image(
      of: displayList, size: size, scale: key.scale, resources: resources)
    drawing.remove(key)
    guard let image, key.rendering == rendering else { return }
    images[key] = image
    markUsed(key)
  }

  private func markUsed(_ key: BandKey) {
    recentlyUsed.removeAll { $0 == key }
    recentlyUsed.append(key)
    while recentlyUsed.count > capacity {
      images[recentlyUsed.removeFirst()] = nil
    }
  }

  /// The list drawn into an image, with how long it took in the log; nil
  /// when it cannot be drawn.
  @concurrent
  private static func image(
    of displayList: DisplayList,
    size: Size,
    scale: Double,
    resources: RasterResources
  ) async -> CGImage? {
    TimingLog.measure("Band of \(size.width) by \(size.height) at \(scale)x") {
      let bitmap = try? CoreGraphicsRasterizer().render(
        displayList, size: size, scale: scale, resources: resources)
      return try? bitmap?.makeImage()
    }
  }
}
