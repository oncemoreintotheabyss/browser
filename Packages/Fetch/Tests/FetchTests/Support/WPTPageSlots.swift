/// How many test pages run against wptserve at once. Swift Testing runs every page file in
/// parallel, so without a limit several hundred pages send their requests to the one wptserve
/// together. It then answers some after `WPTServer`'s network timeout, and which pages fail
/// depends on the load rather than on the engine. A few pages at a time keep every answer prompt.
/// A page's time limit counts its wait for a slot, so the suites that run pages allow ten
/// minutes: every page file starts at once, and the last ones wait for all the others.
actor WPTPageSlots {
  static let shared = WPTPageSlots(count: 16)

  private var free: Int
  private var waiting: [CheckedContinuation<Void, Never>] = []

  init(count: Int) {
    free = count
  }

  /// Waits for a free slot and takes it.
  func take() async {
    guard free == 0 else {
      free -= 1
      return
    }
    await withCheckedContinuation { waiting.append($0) }
  }

  /// Gives a slot back, to the page that has waited longest for one.
  func give() {
    guard waiting.isEmpty else {
      waiting.removeFirst().resume()
      return
    }
    free += 1
  }
}
