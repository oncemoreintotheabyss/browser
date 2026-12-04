/// A target object's map of animation frame callbacks and its animation frame
/// callback identifier
/// (https://html.spec.whatwg.org/multipage/imagebitmap-and-animations.html#list-of-animation-frame-callbacks).
/// A window's target object is its document.
struct AnimationFrameCallbacks<Callback> {
  /// The ordered map, as handle and callback pairs in the order they were set.
  private(set) var entries: [(handle: UInt32, callback: Callback)] = []
  private var identifier: UInt32 = 0

  var isEmpty: Bool { entries.isEmpty }

  /// Steps 3 to 6 of `requestAnimationFrame(callback)`.
  mutating func request(_ callback: Callback) -> UInt32 {
    identifier &+= 1
    entries.append((identifier, callback))
    return identifier
  }

  /// Removes callbacks[handle], returning the callback that was there.
  mutating func remove(_ handle: UInt32) -> Callback? {
    guard let index = entries.firstIndex(where: { $0.handle == handle }) else { return nil }
    return entries.remove(at: index).callback
  }

  /// Removes every callback, returning them.
  mutating func removeAll() -> [Callback] {
    defer { entries = [] }
    return entries.map(\.callback)
  }
}
