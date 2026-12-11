import CoreGraphics
import DisplayList
import Observation
import Raster

/// The pictures of a page's bands, drawn off the main actor and kept, so
/// scrolling back over a band only shows its picture again.
///
/// Pictures belong to one rendering: showing a new one drops the others, except that the last
/// rendering's pictures stand in for their bands until the new ones are drawn, so a page drawn
/// again (as its images land) does not blank. At most `capacity` are kept, the least recently
/// asked for going first.
@MainActor
@Observable
final class BandImageCache {
  /// How many pictures are kept by default: at 900 by 1024 CSS pixels and
  /// 2x a picture takes 7.4 MB, so about 180 MB.
  static let defaultCapacity = 24

  private(set) var images: [BandKey: CGImage] = [:]

  /// The pictures of the rendering shown before, by band and scale, until each band's new
  /// picture is drawn.
  private(set) var standIns: [StandInKey: CGImage] = [:]

  struct StandInKey: Hashable {
    let band: Int
    let scale: Double
  }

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

  /// A new rendering is on screen: the pictures of the one shown until now stand in for their
  /// bands, and every other picture is dropped.
  func show(rendering: Int) {
    guard rendering != self.rendering else { return }
    let outgoing = self.rendering
    self.rendering = rendering
    standIns = [:]
    for (key, image) in images where key.rendering == outgoing {
      standIns[StandInKey(band: key.band, scale: key.scale)] = image
    }
    images = images.filter { $0.key.rendering == rendering }
    recentlyUsed.removeAll { $0.rendering != rendering }
  }

  /// What to show for the band `key` names at `size`: its picture, or, until that is drawn, the
  /// last rendering's picture of the band when it has the same size; nil when there is neither.
  func picture(for key: BandKey, size: Size) -> CGImage? {
    if let image = images[key] { return image }
    guard let standIn = standIns[StandInKey(band: key.band, scale: key.scale)],
      standIn.width == Int((size.width * key.scale).rounded()),
      standIn.height == Int((size.height * key.scale).rounded())
    else { return nil }
    return standIn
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
    standIns[StandInKey(band: key.band, scale: key.scale)] = nil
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
