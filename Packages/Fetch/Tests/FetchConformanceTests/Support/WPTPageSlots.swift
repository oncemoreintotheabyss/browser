import Testing

/// How many test pages run against wptserve at once. Swift Testing runs every page file in
/// parallel, so without a limit several hundred pages send their requests to the one wptserve
/// together. It then answers some after `WPTServer`'s network timeout, and which pages fail
/// depends on the load rather than on the engine. A few pages at a time keep every answer prompt.
///
/// A page run again because it failed unexpectedly takes every slot (`takeAll()`), so it runs
/// with no other page of this run loading wptserve (#3054).
actor WPTPageSlots {
  static let shared = WPTPageSlots(count: 16)

  /// The time limit of a suite that runs pages. A page's time limit counts its wait for a slot:
  /// every page file starts at once, and the last ones wait for all the others, which on a busy
  /// machine (`script/ci-local` builds two checkouts at once, and other agents' runs share the
  /// laptop) took over thirty minutes (#3054). A page cannot hang by itself, since the harness
  /// runs it on a virtual clock and every fetch has a network timeout, so the limit only
  /// guards against a stuck run.
  static let suiteTimeLimit = TimeLimitTrait.Duration.minutes(120)

  private struct Waiter {
    var slots: Int
    var continuation: CheckedContinuation<Void, Never>
  }

  let count: Int
  private var free: Int
  private var waiting: [Waiter] = []

  init(count: Int) {
    self.count = count
    free = count
  }

  /// How many pages wait for slots.
  var waitingCount: Int { waiting.count }

  /// Waits for a free slot and takes it.
  func take() async {
    await take(slots: 1)
  }

  /// Waits until every slot is free and takes them all. Pages that ask after this one wait
  /// behind it, so it does not wait forever.
  func takeAll() async {
    await take(slots: count)
  }

  /// Gives one slot back.
  func give() {
    give(slots: 1)
  }

  /// Gives back every slot `takeAll()` took.
  func giveAll() {
    give(slots: count)
  }

  /// Takes `slots` slots, waiting in line behind every page that asked first.
  private func take(slots: Int) async {
    if waiting.isEmpty && free >= slots {
      free -= slots
      return
    }
    await withCheckedContinuation { waiting.append(Waiter(slots: slots, continuation: $0)) }
  }

  /// Gives `slots` slots back, to the pages that have waited longest, in order, as long as
  /// there are enough for the first in line.
  private func give(slots: Int) {
    free += slots
    while let first = waiting.first, first.slots <= free {
      free -= first.slots
      waiting.removeFirst().continuation.resume()
    }
  }
}
