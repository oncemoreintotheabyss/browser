import CoreGraphics
import DisplayList
import Synchronization

/// Decoded images by the identifier display lists name them with, within a
/// memory budget. The least recently used images are dropped first.
///
/// Safe to share between threads: its state is behind a `Mutex`, and what it
/// hands out (`DecodedImage`, `CGImage`) is immutable and `Sendable`.
public final class ImageCache: Sendable {
  private struct Entry {
    let image: DecodedImage
    var lastUse: UInt64
  }

  private struct State {
    var entries: [ImageIdentifier: Entry] = [:]
    var byteCount = 0
    var clock: UInt64 = 0

    mutating func tick() -> UInt64 {
      clock += 1
      return clock
    }
  }

  /// The most bytes of decoded pixels the cache holds.
  public let byteBudget: Int
  private let state = Mutex(State())

  public init(byteBudget: Int) {
    self.byteBudget = byteBudget
  }

  /// Bytes of decoded pixels held now.
  public var byteCount: Int { state.withLock { $0.byteCount } }

  public var count: Int { state.withLock { $0.entries.count } }

  /// Stores `image` under `identifier`, replacing what was there, and drops
  /// the least recently used images until the cache is within its budget.
  /// An image larger than the whole budget is not stored; returns whether
  /// it was.
  @discardableResult
  public func insert(_ image: DecodedImage, for identifier: ImageIdentifier) -> Bool {
    guard image.byteCount <= byteBudget else { return false }
    state.withLock { state in
      if let old = state.entries[identifier] {
        state.byteCount -= old.image.byteCount
      }
      state.entries[identifier] = Entry(image: image, lastUse: state.tick())
      state.byteCount += image.byteCount
      while state.byteCount > byteBudget {
        Self.evictLeastRecentlyUsed(from: &state)
      }
    }
    return true
  }

  /// The image under `identifier`, which now counts as recently used.
  public func image(for identifier: ImageIdentifier) -> DecodedImage? {
    state.withLock { state in
      guard var entry = state.entries[identifier] else { return nil }
      entry.lastUse = state.tick()
      state.entries[identifier] = entry
      return entry.image
    }
  }

  public func remove(_ identifier: ImageIdentifier) {
    state.withLock { state in
      if let old = state.entries.removeValue(forKey: identifier) {
        state.byteCount -= old.image.byteCount
      }
    }
  }

  /// The images a display list names, in the form `RasterResources(images:)`
  /// takes. Identifiers the cache does not hold are left out; Raster draws
  /// nothing for them.
  public func rasterImages(for identifiers: some Sequence<ImageIdentifier>) -> [ImageIdentifier:
    CGImage]
  {
    var images: [ImageIdentifier: CGImage] = [:]
    for identifier in identifiers {
      images[identifier] = image(for: identifier)?.image
    }
    return images
  }

  /// The images `displayList`'s `drawImage` commands name.
  public func rasterImages(for displayList: DisplayList) -> [ImageIdentifier: CGImage] {
    let identifiers = displayList.commands.compactMap { command -> ImageIdentifier? in
      guard case .drawImage(let image, _, _) = command else { return nil }
      return image
    }
    return rasterImages(for: identifiers)
  }

  /// A linear search: simple, and fast enough for the hundreds of images a
  /// page has.
  private static func evictLeastRecentlyUsed(from state: inout State) {
    guard let oldest = state.entries.min(by: { $0.value.lastUse < $1.value.lastUse }) else {
      return
    }
    state.entries.removeValue(forKey: oldest.key)
    state.byteCount -= oldest.value.image.byteCount
  }
}
